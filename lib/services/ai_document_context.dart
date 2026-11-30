import 'dart:io';

import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Extracts each PDF page once per file version. This is local-only work.
class AiDocumentTextCache {
  AiDocumentTextCache._();

  static final Map<String, Future<List<String>>> _cache = {};
  static final Map<String, List<String>> _ocrOverrides = {};

  static Future<List<String>> load(
    String path, {
    void Function(int, int)? onProgress,
  }) async {
    final file = File(path);
    final stat = await file.stat();
    final key = '$path:${stat.modified.millisecondsSinceEpoch}:${stat.size}';
    final override = _ocrOverrides[path];
    if (override != null) return override;
    final pending = _cache.putIfAbsent(key, () => _extract(path, onProgress));
    try {
      return await pending;
    } catch (_) {
      _cache.remove(key);
      rethrow;
    }
  }

  static Future<List<String>> _extract(
    String path,
    void Function(int, int)? progress,
  ) async {
    final document = PdfDocument(inputBytes: await File(path).readAsBytes());
    try {
      final pages = <String>[];
      final count = document.pages.count;
      for (var i = 0; i < count; i++) {
        pages.add(
          PdfTextExtractor(
            document,
          ).extractText(startPageIndex: i, endPageIndex: i).trim(),
        );
        progress?.call(i + 1, count);
        // Let the UI paint the extraction progress between pages for long files.
        await Future<void>.delayed(Duration.zero);
      }
      return pages;
    } finally {
      document.dispose();
    }
  }

  static void useOcrText(String path, String text) {
    final pages = List<String>.filled(1, text);
    final markers = RegExp(r'--- Page (\d+) ---\s*');
    final matches = markers.allMatches(text).toList();
    if (matches.isNotEmpty) {
      pages
        ..clear()
        ..addAll(List<String>.filled(int.parse(matches.last.group(1)!), ''));
      for (var i = 0; i < matches.length; i++) {
        final start = matches[i].end;
        final end = i + 1 < matches.length ? matches[i + 1].start : text.length;
        pages[int.parse(matches[i].group(1)!) - 1] = text
            .substring(start, end)
            .trim();
      }
    }
    _ocrOverrides[path] = pages;
  }

  static void clear(String path) {
    _ocrOverrides.remove(path);
    _cache.removeWhere((key, _) => key.startsWith('$path:'));
  }
}

class AiContextChunk {
  const AiContextChunk(this.text, this.pages);
  final String text;
  final Set<int> pages;
}

/// Keyword based retrieval; kept separate so it can later be replaced by
/// embeddings without changing the Firebase integration.
class AiDocumentChunkSelector {
  static const int targetWords = 900;
  static const int wholeDocumentLimit = 24000;
  static const int requestLimit = 28000;

  List<AiContextChunk> chunk(List<String> pages) {
    final result = <AiContextChunk>[];
    var words = <String>[];
    var chunkPages = <int>{};
    void flush() {
      if (words.isEmpty) return;
      result.add(
        AiContextChunk(
          '${chunkPages.map((p) => '[Page $p]').join(' ')}\n${words.join(' ')}',
          Set.of(chunkPages),
        ),
      );
      words = <String>[];
      chunkPages = <int>{};
    }

    for (var index = 0; index < pages.length; index++) {
      final pageNo = index + 1;
      final pageWords = pages[index]
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toList();
      for (var start = 0; start < pageWords.length; start += targetWords) {
        final slice = pageWords.skip(start).take(targetWords).toList();
        if (words.length + slice.length > targetWords) flush();
        words.addAll(slice);
        chunkPages.add(pageNo);
      }
    }
    flush();
    return result;
  }

  List<AiContextChunk> select(List<String> pages, String query) {
    final chunks = chunk(pages);
    if (chunks.isEmpty) return const [];
    final total = pages.fold<int>(0, (sum, page) => sum + page.length);
    if (total <= wholeDocumentLimit) {
      return [
        AiContextChunk(
          List.generate(
            pages.length,
            (i) => '[Page ${i + 1}]\n${pages[i]}',
          ).join('\n\n'),
          {for (var i = 1; i <= pages.length; i++) i},
        ),
      ];
    }
    final terms = query
        .toLowerCase()
        .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
        .where((s) => s.length > 2)
        .toSet();
    final ranked = chunks.map((c) {
      final body = c.text.toLowerCase();
      final score = terms.fold<int>(
        0,
        (sum, term) => sum + (body.contains(term) ? 1 : 0),
      );
      return (chunk: c, score: score);
    }).toList()..sort((a, b) => b.score.compareTo(a.score));
    final selected = ranked.take(4).map((e) => e.chunk).toList();
    var joined = selected.map((e) => e.text).join('\n\n');
    if (joined.length > requestLimit) {
      joined = joined.substring(0, requestLimit);
    }
    return [AiContextChunk(joined, selected.expand((e) => e.pages).toSet())];
  }
}
