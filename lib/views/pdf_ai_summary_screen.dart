import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/library_item.dart';
import '../services/ai_consent.dart';
import '../services/ai_service.dart';

class PdfAiSummaryScreen extends StatefulWidget {
  const PdfAiSummaryScreen({
    super.key,
    required this.item,
    required this.currentPage,
  });
  final LibraryItem item;
  final int currentPage;

  @override
  State<PdfAiSummaryScreen> createState() => _PdfAiSummaryScreenState();
}

class _PdfAiSummaryScreenState extends State<PdfAiSummaryScreen> {
  StreamSubscription<String>? _subscription;
  List<String>? _pages;
  String _scope = 'whole';
  String _style = 'short';
  String _result = '';
  Object? _error;
  bool _busy = false;
  int _readPage = 0, _pageCount = 0;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scopes = {'whole': l10n.aiWholeDocument, 'page': l10n.aiCurrentPage};
    final styles = {
      'short': l10n.aiShort,
      'detailed': l10n.aiDetailed,
      'bullets': l10n.aiBullets,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.aiSummarizeTitle),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close_rounded),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              l10n.aiSummaryScope,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: [
                for (final entry in scopes.entries)
                  ButtonSegment(value: entry.key, label: Text(entry.value)),
              ],
              selected: {_scope},
              onSelectionChanged: _busy
                  ? null
                  : (value) => setState(() => _scope = value.first),
            ),
            const SizedBox(height: 18),
            Text(
              l10n.aiSummaryStyle,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final entry in styles.entries)
                  ChoiceChip(
                    label: Text(entry.value),
                    selected: _style == entry.key,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _style = entry.key),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _busy ? _stop : _generate,
              icon: Icon(
                _busy ? Icons.stop_rounded : Icons.auto_awesome_rounded,
              ),
              label: Text(_busy ? l10n.aiStop : l10n.aiGenerate),
            ),
            if (_busy && _result.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Center(
                  child: Column(
                    children: [
                      const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _pageCount > 0
                            ? '${l10n.aiReading} $_readPage/$_pageCount'
                            : l10n.aiThinking,
                      ),
                    ],
                  ),
                ),
              ),
            if (_error != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _error is AiServiceException &&
                                (_error as AiServiceException).failure ==
                                    AiFailure.noText
                            ? l10n.aiNoText
                            : _error is AiServiceException &&
                                  (_error as AiServiceException).failure ==
                                      AiFailure.network
                            ? l10n.aiNetwork
                            : _error is AiServiceException &&
                                  (_error as AiServiceException).failure ==
                                      AiFailure.password
                            ? l10n.aiPassword
                            : _error is AiServiceException &&
                                  (_error as AiServiceException).failure ==
                                      AiFailure.limit
                            ? l10n.aiLimit
                            : _error is AiServiceException &&
                                  (_error as AiServiceException).failure ==
                                      AiFailure.quota
                            ? l10n.aiQuota
                            : l10n.aiError,
                      ),
                      if (kDebugMode && _error != null) ...[
                        const SizedBox(height: 4),
                        Builder(
                          builder: (context) {
                            final failure = _error is AiServiceException
                                ? (_error as AiServiceException).failure
                                : AiFailure.service;
                            final rawObj = _error is AiServiceException
                                ? ((_error as AiServiceException).cause ?? _error)
                                : _error;
                            final rawStr = rawObj?.toString() ?? '';
                            final truncatedRaw = rawStr.length > 200
                                ? rawStr.substring(0, 200)
                                : rawStr;
                            return Text(
                              '[DEBUG] Category: ${failure.name}\n$truncatedRaw',
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(context).colorScheme.error,
                              ),
                            );
                          },
                        ),
                      ],
                      TextButton(
                        onPressed: _busy ? null : _generate,
                        child: Text(l10n.aiRetry),
                      ),
                    ],
                  ),
                ),
              ),
            if (_result.isNotEmpty)
              Card(
                margin: const EdgeInsets.only(top: 18),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _result,
                        textDirection: _rtl(_result)
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        textAlign: _rtl(_result)
                            ? TextAlign.right
                            : TextAlign.start,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.end,
                        children: [
                          IconButton(
                            tooltip: l10n.aiCopy,
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: _result));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l10n.aiCopied)),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded),
                          ),
                          IconButton(
                            tooltip: l10n.aiShare,
                            onPressed: () => SharePlus.instance.share(
                              ShareParams(text: _result),
                            ),
                            icon: const Icon(Icons.share_outlined),
                          ),
                          IconButton(
                            tooltip: l10n.aiSaveText,
                            onPressed: _save,
                            icon: const Icon(Icons.save_alt_rounded),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  bool _rtl(String text) => RegExp(r'[\u0590-\u08FF]').hasMatch(text);

  Future<void> _generate() async {
    if (_busy || !await AiConsent.request(context) || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
      _result = '';
    });
    try {
      _pages ??= await AiService.instance.loadDocument(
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
      var source = _pages!;
      if (_scope == 'page') {
        final index = widget.currentPage - 1;
        source = index >= 0 && index < source.length
            ? [...List<String>.filled(index, ''), source[index]]
            : const [];
      }
      final style = switch (_style) {
        'short' => 'short',
        'detailed' => 'detailed',
        _ => 'bullet points',
      };
      _subscription = AiService.instance
          .summarize(
            pageTexts: source,
            style: style,
            answerLanguage: _appLanguage(),
          )
          .listen(
            (part) {
              if (mounted) setState(() => _result += part);
            },
            onError: (Object error) {
              if (mounted) {
                setState(() {
                  _error = error;
                  _busy = false;
                });
              }
            },
            onDone: () {
              if (mounted) setState(() => _busy = false);
            },
          );
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _busy = false;
        });
      }
    }
  }

  void _stop() {
    _subscription?.cancel();
    setState(() => _busy = false);
  }

  String _appLanguage() =>
      switch (AppLocalizations.of(context).localeName.split('_').first) {
        'de' => 'German',
        'es' => 'Spanish',
        'fr' => 'French',
        'it' => 'Italian',
        'ja' => 'Japanese',
        'ko' => 'Korean',
        'nl' => 'Dutch',
        'pt' => 'Portuguese',
        'ru' => 'Russian',
        'zh' => 'Chinese',
        _ => 'English',
      };

  Future<void> _save() async {
    final dir = await getApplicationDocumentsDirectory();
    final name = widget.item.name
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')
        .replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
    final file = File('${dir.path}/$name-summary.txt');
    await file.writeAsString(_result);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).aiSavedText(file.path)),
        ),
      );
    }
  }
}
