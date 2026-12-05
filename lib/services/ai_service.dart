import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ai_document_context.dart';

const String aiGeminiModelName = 'gemini-3.8-flash';
const int aiDailyRequestLimit = 30;

class AiConversationTurn {
  const AiConversationTurn(this.question, this.answer);
  final String question;
  final String answer;
}

enum AiFailure {
  limit,
  quota,
  noText,
  password,
  network,
  appCheck,
  permission,
  modelNotFound,
  service,
}

class AiServiceException implements Exception {
  const AiServiceException(this.failure, [this.cause, this.stackTrace]);
  final AiFailure failure;
  final Object? cause;
  final StackTrace? stackTrace;
}

/// All Gemini access is isolated here, using Firebase AI Logic only.
class AiService {
  AiService._();
  static final AiService instance = AiService._();

  static const String systemInstruction =
      'Answer only from the supplied document context. If the answer is not present, say that clearly. Cite every factual answer with page markers exactly like [Page 3]. Reply in the same language as the user question. Keep the answer clear and well structured.';

  final AiDocumentChunkSelector _selector = AiDocumentChunkSelector();
  GenerativeModel? _model;

  GenerativeModel get _generativeModel =>
      _model ??= FirebaseAI.googleAI().generativeModel(
        model: aiGeminiModelName,
        systemInstruction: Content.system(systemInstruction),
      );

  Future<List<String>> loadDocument(
    String path, {
    void Function(int, int)? onProgress,
  }) async {
    try {
      return await AiDocumentTextCache.load(path, onProgress: onProgress);
    } catch (error) {
      final message = error.toString().toLowerCase();
      if (message.contains('password') || message.contains('encrypted')) {
        throw AiServiceException(AiFailure.password, error);
      }
      rethrow;
    }
  }

  Stream<String> askQuestion({
    required String question,
    required List<String> pageTexts,
    List<AiConversationTurn> history = const [],
  }) async* {
    final pages = _usablePages(pageTexts);
    if (pages.isEmpty) throw const AiServiceException(AiFailure.noText);
    final chunks = _selector.select(pages, question);
    final prompt = <Content>[];
    for (final turn in history.takeLast(6)) {
      prompt
        ..add(Content.text(turn.question))
        ..add(Content.model([TextPart(turn.answer)]));
    }
    prompt.add(
      Content.text(
        'Document context:\n${chunks.first.text}\n\nQuestion: $question',
      ),
    );
    yield* _stream(prompt);
  }

  Stream<String> summarize({
    required List<String> pageTexts,
    required String style,
    String answerLanguage = 'English',
  }) async* {
    final pages = _usablePages(pageTexts);
    if (pages.isEmpty) throw const AiServiceException(AiFailure.noText);
    final chunks = _selector.chunk(pages);
    if (chunks.isEmpty) throw const AiServiceException(AiFailure.noText);
    if (chunks.length == 1 &&
        chunks.first.text.length <= AiDocumentChunkSelector.requestLimit) {
      yield* _stream([
        Content.text(
          'Summarize the following document using this style: $style. Write the summary in $answerLanguage. Include relevant page citations.\n${chunks.first.text}',
        ),
      ]);
      return;
    }
    final partials = <String>[];
    for (final chunk in chunks) {
      partials.add(
        await _collect([
          Content.text(
            'Summarize this part in concise notes, preserving page citations. Style: $style. Write in $answerLanguage.\n${chunk.text}',
          ),
        ]),
      );
    }
    yield* _stream([
      Content.text(
        'Combine these part summaries into one coherent document summary. Style: $style. Write in $answerLanguage. Keep page citations and remove repetition.\n${partials.join('\n\n')}',
      ),
    ]);
  }

  Stream<String> explainText(
    String selectedText, {
    int? pageNumber,
    String? translateTo,
    String answerLanguage = 'English',
  }) async* {
    final instruction = translateTo == null
        ? 'Explain this selected text simply and briefly in $answerLanguage.'
        : 'Explain this selected text simply and briefly, then translate the explanation into $translateTo.';
    final page = pageNumber == null ? '' : '[Page $pageNumber]\n';
    final boundedText =
        selectedText.length > AiDocumentChunkSelector.requestLimit
        ? selectedText.substring(0, AiDocumentChunkSelector.requestLimit)
        : selectedText;
    yield* _stream([
      Content.text(
        '$instruction\nUse only the selected text below. If a page number is available, cite it.\n\n$page$boundedText',
      ),
    ]);
  }

  Stream<String> _stream(Iterable<Content> prompt) async* {
    await _consumeDailyRequest();
    try {
      await for (final response in _generativeModel.generateContentStream(
        prompt,
      )) {
        final text = response.text;
        if (text != null && text.isNotEmpty) yield text;
      }
    } catch (error, stackTrace) {
      if (error is AiServiceException) rethrow;
      debugPrint('[AI_ERROR] Exception type: ${error.runtimeType}');
      debugPrint('[AI_ERROR] Exception message: $error');
      debugPrint('[AI_ERROR] Stack trace:\n$stackTrace');
      _logAppCheckToken();
      final failure = _classifyError(error);
      throw AiServiceException(failure, error, stackTrace);
    }
  }

  void _logAppCheckToken() {
    if (kDebugMode) {
      try {
        FirebaseAppCheck.instance.getToken().then((token) {
          if (token != null && token.isNotEmpty) {
            debugPrint('[APP_CHECK_TOKEN] $token');
          }
        }).catchError((Object e) {
          debugPrint('[APP_CHECK_TOKEN] Error retrieving token: $e');
        });
      } catch (e) {
        debugPrint('[APP_CHECK_TOKEN] Exception: $e');
      }
    }
  }

  AiFailure _classifyError(Object error) {
    if (error is SocketException) return AiFailure.network;
    final message = error.toString().toLowerCase();
    if (message.contains('socket') ||
        message.contains('timed out') ||
        message.contains('failed host lookup') ||
        message.contains('network is unreachable')) {
      return AiFailure.network;
    }
    if (message.contains('quota') ||
        message.contains('resource_exhausted') ||
        message.contains('rate limit')) {
      return AiFailure.quota;
    }
    if (message.contains('app check') ||
        message.contains('appcheck') ||
        message.contains('app_check') ||
        message.contains('attestation') ||
        message.contains('firebase_app_check')) {
      return AiFailure.appCheck;
    }
    if (message.contains('permission') ||
        message.contains('unauthorized') ||
        message.contains('forbidden')) {
      return AiFailure.permission;
    }
    if (message.contains('model') &&
        (message.contains('not found') || message.contains('404'))) {
      return AiFailure.modelNotFound;
    }
    return AiFailure.service;
  }

  Future<String> _collect(Iterable<Content> prompt) async {
    final output = StringBuffer();
    await for (final part in _stream(prompt)) {
      output.write(part);
    }
    return output.toString();
  }

  Future<void> _consumeDailyRequest() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final savedDay = prefs.getString('ai.request.day');
    var count = prefs.getInt('ai.request.count') ?? 0;
    if (savedDay != today) count = 0;
    if (count >= aiDailyRequestLimit) {
      throw const AiServiceException(AiFailure.limit);
    }
    await prefs.setString('ai.request.day', today);
    await prefs.setInt('ai.request.count', count + 1);
  }

  List<String> _usablePages(List<String> pages) =>
      pages.map((p) => p.trim()).toList();
}

extension _TakeLast<T> on List<T> {
  Iterable<T> takeLast(int count) => skip(length > count ? length - count : 0);
}
