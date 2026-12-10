import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/generated/app_localizations.dart';
import '../services/ai_consent.dart';
import '../services/ai_service.dart';

class PdfAiExplainSheet extends StatefulWidget {
  const PdfAiExplainSheet({
    super.key,
    required this.selectedText,
    required this.pageNumber,
  });
  final String selectedText;
  final int pageNumber;

  static Future<void> show(BuildContext context, String text, int page) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => PdfAiExplainSheet(selectedText: text, pageNumber: page),
      );

  @override
  State<PdfAiExplainSheet> createState() => _PdfAiExplainSheetState();
}

class _PdfAiExplainSheetState extends State<PdfAiExplainSheet> {
  StreamSubscription<String>? _subscription;
  String _answer = '';
  String? _translateTo;
  Object? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final languages = <String, String>{
      'English': l10n.aiLanguageEnglish,
      'Urdu': l10n.aiLanguageUrdu,
      'Arabic': l10n.aiLanguageArabic,
      'Spanish': l10n.aiLanguageSpanish,
      'French': l10n.aiLanguageFrench,
      'German': l10n.aiLanguageGerman,
      'Hindi': l10n.aiLanguageHindi,
    };
    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        4,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 18,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.aiExplainTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 92),
            child: SingleChildScrollView(
              child: Text(
                widget.selectedText,
                maxLines: 8,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (_busy && _answer.isEmpty)
            Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 9),
                Text(l10n.aiThinking),
              ],
            ),
          if (_answer.isNotEmpty)
            Flexible(
              child: SingleChildScrollView(
                child: SelectableText(
                  _answer,
                  textDirection: _rtl(_answer)
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  textAlign: _rtl(_answer) ? TextAlign.right : TextAlign.start,
                ),
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _error is AiServiceException &&
                              (_error as AiServiceException).failure ==
                                  AiFailure.network
                          ? l10n.aiNetwork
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
                  ),
                  TextButton(
                    onPressed: _busy ? null : _start,
                    child: Text(l10n.aiRetry),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _busy
                    ? null
                    : () async {
                        final selected = await showModalBottomSheet<String>(
                          context: context,
                          builder: (ctx) => SafeArea(
                            child: ListView(
                              shrinkWrap: true,
                              children: [
                                ListTile(
                                  title: Text(l10n.aiTranslateTo),
                                  enabled: false,
                                ),
                                for (final entry in languages.entries)
                                  ListTile(
                                    title: Text(entry.value),
                                    onTap: () => Navigator.pop(ctx, entry.key),
                                  ),
                              ],
                            ),
                          ),
                        );
                        if (selected != null && mounted) {
                          setState(() {
                            _translateTo = selected;
                            _answer = '';
                          });
                          await _start();
                        }
                      },
                icon: const Icon(Icons.translate_rounded),
                label: Text(l10n.aiTranslate),
              ),
              IconButton(
                tooltip: l10n.aiCopy,
                onPressed: _answer.isEmpty
                    ? null
                    : () {
                        Clipboard.setData(ClipboardData(text: _answer));
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(l10n.aiCopied)));
                      },
                icon: const Icon(Icons.copy_rounded),
              ),
              if (_busy)
                TextButton(
                  onPressed: () {
                    _subscription?.cancel();
                    setState(() => _busy = false);
                  },
                  child: Text(l10n.aiStop),
                ),
            ],
          ),
        ],
      ),
    );
  }

  bool _rtl(String text) => RegExp(r'[\u0590-\u08FF]').hasMatch(text);

  Future<void> _start() async {
    if (_busy || !await AiConsent.request(context) || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    _subscription = AiService.instance
        .explainText(
          widget.selectedText,
          pageNumber: widget.pageNumber,
          translateTo: _translateTo,
          answerLanguage: _appLanguage(),
        )
        .listen(
          (part) {
            if (mounted) setState(() => _answer += part);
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
}
