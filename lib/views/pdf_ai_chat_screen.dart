import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../controllers/pdf_actions_controller.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/library_item.dart';
import '../services/ai_document_context.dart';
import '../services/ai_consent.dart';
import '../services/ai_service.dart';

class PdfAiChatScreen extends StatefulWidget {
  const PdfAiChatScreen({super.key, required this.item, this.onPageCitation});
  final LibraryItem item;
  final ValueChanged<int>? onPageCitation;

  @override
  State<PdfAiChatScreen> createState() => _PdfAiChatScreenState();
}

class _ChatMessage {
  _ChatMessage({
    required this.question,
    required this.text,
    this.pending = false,
  });
  final bool question;
  String text;
  AiFailure? failure;
  Object? rawError;
  bool pending;
}

class _PdfAiChatScreenState extends State<PdfAiChatScreen> {
  final _message = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_ChatMessage>[];
  StreamSubscription<String>? _subscription;
  List<String>? _pageTexts;
  String? _pendingQuestion;
  bool _busy = false, _reading = false;
  int _readPage = 0, _pageCount = 0, _assistantIndex = -1;

  @override
  void dispose() {
    _subscription?.cancel();
    _message.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.aiChatTitle),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close_rounded),
        ),
        actions: [
          TextButton.icon(
            onPressed: _busy ? null : _newChat,
            icon: const Icon(Icons.add_comment_outlined, size: 18),
            label: Text(l10n.aiNewChat),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _messages.isEmpty
                  ? _emptyState(context)
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) =>
                          _messageBubble(context, _messages[index], index),
                    ),
            ),
            if (_reading)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Text(
                  _pageCount > 0
                      ? '${l10n.aiReading} $_readPage/$_pageCount'
                      : l10n.aiReading,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 7, 12, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _message,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _send(_message.text),
                      decoration: InputDecoration(
                        hintText: l10n.aiAskHint,
                        filled: true,
                        fillColor: theme.colorScheme.surfaceContainerLow,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_busy)
                    TextButton.icon(
                      onPressed: _stop,
                      icon: const Icon(Icons.stop_rounded),
                      label: Text(l10n.aiStop),
                    ),
                  IconButton.filled(
                    tooltip: l10n.send,
                    onPressed: _busy || _message.text.trim().isEmpty
                        ? null
                        : () => _send(_message.text),
                    icon: const Icon(Icons.arrow_upward_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final suggestions = [
      l10n.aiSuggestionSummary,
      l10n.aiSuggestionPoints,
      l10n.aiSuggestionEntities,
    ];
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_awesome_rounded,
              size: 42,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.aiEmptyTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              l10n.aiEmptySubtitle(widget.item.name),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            for (final suggestion in suggestions)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ActionChip(
                  label: Text(suggestion),
                  onPressed: () => _send(suggestion),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _messageBubble(BuildContext context, _ChatMessage message, int index) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isUser = message.question;
    final rtl = _isRtl(
      message.text.isEmpty ? (_pendingQuestion ?? '') : message.text,
    );
    final background = isUser
        ? theme.colorScheme.primaryContainer
        : theme.colorScheme.surfaceContainerLow;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .86,
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: isUser
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: message.pending && message.text.isEmpty
                    ? _typing(theme, l10n)
                    : message.failure != null
                    ? _errorContent(context, message, index)
                    : _citationText(context, message.text, rtl),
              ),
              if (!isUser &&
                  message.failure == null &&
                  !message.pending &&
                  message.text.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: l10n.aiCopy,
                      onPressed: () =>
                          Clipboard.setData(ClipboardData(text: message.text)),
                      icon: const Icon(Icons.copy_rounded, size: 17),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: l10n.aiShare,
                      onPressed: () => SharePlus.instance.share(
                        ShareParams(text: message.text),
                      ),
                      icon: const Icon(Icons.share_outlined, size: 17),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: l10n.aiRegenerate,
                      onPressed: _busy ? null : () => _regenerate(index),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typing(ThemeData theme, AppLocalizations l10n) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: theme.colorScheme.primary,
        ),
      ),
      const SizedBox(width: 9),
      Text(
        _reading ? l10n.aiReading : l10n.aiThinking,
        style: theme.textTheme.bodyMedium,
      ),
    ],
  );

  Widget _errorContent(BuildContext context, _ChatMessage message, int index) {
    final l10n = AppLocalizations.of(context);
    final detail = switch (message.failure!) {
      AiFailure.limit => l10n.aiLimit,
      AiFailure.quota => l10n.aiQuota,
      AiFailure.noText => l10n.aiNoText,
      AiFailure.password => l10n.aiPassword,
      AiFailure.network => l10n.aiNetwork,
      AiFailure.appCheck => l10n.aiError,
      AiFailure.permission => l10n.aiError,
      AiFailure.modelNotFound => l10n.aiError,
      AiFailure.service => l10n.aiError,
    };
    final rawString = message.rawError?.toString() ?? '';
    final truncatedRaw = rawString.length > 200
        ? rawString.substring(0, 200)
        : rawString;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(detail),
        if (kDebugMode && message.failure != null) ...[
          const SizedBox(height: 4),
          Text(
            '[DEBUG] Category: ${message.failure!.name}${truncatedRaw.isNotEmpty ? '\n$truncatedRaw' : ''}',
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
        Wrap(
          spacing: 4,
          children: [
            if (message.failure != AiFailure.limit)
              TextButton(
                onPressed: _busy ? null : () => _retry(index),
                child: Text(l10n.aiRetry),
              ),
            if (message.failure == AiFailure.noText)
              TextButton(
                onPressed: _busy ? null : _runOcrFirst,
                child: Text(l10n.aiRunOcr),
              ),
          ],
        ),
      ],
    );
  }

  Widget _citationText(BuildContext context, String text, bool rtl) {
    final matches = RegExp(r'\[Page (\d+)\]').allMatches(text).toList();
    if (matches.isEmpty) {
      return Text(
        text,
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        textAlign: rtl ? TextAlign.right : TextAlign.left,
      );
    }
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in matches) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final page = int.parse(match.group(1)!);
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: ActionChip(
              visualDensity: VisualDensity.compact,
              label: Text(match.group(0)!),
              onPressed: widget.onPageCitation == null
                  ? null
                  : () {
                      Navigator.pop(context);
                      WidgetsBinding.instance.addPostFrameCallback(
                        (_) => widget.onPageCitation!(page),
                      );
                    },
            ),
          ),
        ),
      );
      cursor = match.end;
    }
    if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));
    return Text.rich(
      TextSpan(children: spans),
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      textAlign: rtl ? TextAlign.right : TextAlign.left,
    );
  }

  bool _isRtl(String text) => RegExp(r'[\u0590-\u08FF]').hasMatch(text);

  Future<void> _send(String raw, {bool retry = false}) async {
    final question = raw.trim();
    if (question.isEmpty || _busy) return;
    if (!await AiConsent.request(context) || !mounted) return;
    _pendingQuestion = question;
    setState(() {
      _busy = true;
      _reading = true;
      if (!retry) _messages.add(_ChatMessage(question: true, text: question));
      if (retry && _assistantIndex >= 0) _messages.removeAt(_assistantIndex);
      _assistantIndex = _messages.length;
      _messages.add(_ChatMessage(question: false, text: '', pending: true));
      if (!retry) _message.clear();
    });
    _scrollToEnd();
    try {
      _pageTexts ??= await AiService.instance.loadDocument(
        widget.item.path,
        onProgress: (current, total) {
          if (mounted) {
            setState(() {
              _readPage = current;
              _pageCount = total;
            });
          }
        },
      );
      if (!mounted || !_busy) return;
      setState(() => _reading = false);
      final turns = <AiConversationTurn>[];
      for (var i = 0; i + 1 < _messages.length - 1; i += 2) {
        final q = _messages[i];
        final a = _messages[i + 1];
        if (q.question && !a.question && a.failure == null && a.text.isNotEmpty) {
          turns.add(AiConversationTurn(q.text, a.text));
        }
      }
      _subscription = AiService.instance
          .askQuestion(
            question: question,
            pageTexts: _pageTexts!,
            history: turns,
          )
          .listen(
            (chunk) {
              if (!mounted || _assistantIndex >= _messages.length) return;
              setState(() {
                final response = _messages[_assistantIndex];
                response.pending = false;
                response.text += chunk;
              });
              _scrollToEnd();
            },
            onError: (Object error) {
              if (!mounted || _assistantIndex >= _messages.length) return;
              setState(() {
                final response = _messages[_assistantIndex];
                response.pending = false;
                response.failure = error is AiServiceException
                    ? error.failure
                    : AiFailure.service;
                response.rawError = error is AiServiceException
                    ? (error.cause ?? error)
                    : error;
                _busy = false;
              });
            },
            onDone: () {
              if (mounted) {
                setState(() {
                  _busy = false;
                  _reading = false;
                  if (_assistantIndex < _messages.length &&
                      _assistantIndex >= 0) {
                    _messages[_assistantIndex].pending = false;
                  }
                });
              }
            },
          );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _reading = false;
        _busy = false;
        _messages[_assistantIndex].pending = false;
        _messages[_assistantIndex].failure = error is AiServiceException
            ? error.failure
            : AiFailure.service;
        _messages[_assistantIndex].rawError = error is AiServiceException
            ? (error.cause ?? error)
            : error;
      });
    }
  }

  Future<void> _retry(int index) async {
    if (_pendingQuestion == null) return;
    _assistantIndex = index;
    await _send(_pendingQuestion!, retry: true);
  }

  Future<void> _regenerate(int index) async {
    if (index <= 0) return;
    final question = _messages[index - 1].text;
    _assistantIndex = index;
    await _send(question, retry: true);
  }

  Future<void> _runOcrFirst() async {
    final l10n = AppLocalizations.of(context);
    try {
      setState(() {
        _busy = true;
        _reading = true;
      });
      final result = await PdfActionsController.recognizeText(
        widget.item.path,
        OcrLanguage.auto,
        (_) {},
      );
      AiDocumentTextCache.useOcrText(widget.item.path, result.text);
      _pageTexts = null;
      if (!mounted) return;
      setState(() {
        _reading = false;
        _busy = false;
      });
      await _send(_pendingQuestion ?? l10n.aiSuggestionSummary, retry: true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _reading = false;
        });
      }
    }
  }

  void _stop() {
    _subscription?.cancel();
    setState(() {
      _busy = false;
      _reading = false;
      if (_assistantIndex >= 0 && _assistantIndex < _messages.length) {
        _messages[_assistantIndex].pending = false;
      }
    });
  }

  void _newChat() {
    _subscription?.cancel();
    setState(() {
      _busy = false;
      _reading = false;
      _messages.clear();
      _pendingQuestion = null;
      _pageTexts = null;
      _assistantIndex = -1;
    });
  }

  void _scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    }
  });
}
