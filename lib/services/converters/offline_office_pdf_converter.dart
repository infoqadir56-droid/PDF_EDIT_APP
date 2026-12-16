import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' show Rect, Size;

import 'package:flutter/services.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../models/conversion_job.dart';
import '../converter.dart';
import 'offline_office_parser.dart';

const offlineOfficeInputLimit = 20 * 1024 * 1024;
const offlineOfficeExpandedLimit = 100 * 1024 * 1024;
// Stage 2/3 embedded-image budgets, enforced when those readers are added.
const offlineOfficeMaxEmbeddedImages = 20;
const offlineOfficeMaxEmbeddedImageBytes = 5 * 1024 * 1024;
const offlineOfficeMaxTotalEmbeddedImageBytes = 20 * 1024 * 1024;

class OfflineOfficeException implements Exception {
  const OfflineOfficeException(this.code);
  final String code;

  @override
  String toString() => code;
}

abstract class OfflineOfficePdfConverter implements Converter {
  const OfflineOfficePdfConverter();

  @override
  Future<File> convert(
    ConversionJob job,
    void Function(double) onProgress,
    CancelToken cancel,
  ) async {
    final output = File(job.outputPath);
    final temporary = File('${job.outputPath}.partial');
    var published = false;
    try {
      _checkCancelled(cancel);
      if (job.sourceFiles.length != 1) {
        throw const OfflineOfficeException('OFFLINE_UNSUPPORTED');
      }
      final source = File(job.sourceFiles.single);
      final length = await source.length();
      if (length > offlineOfficeInputLimit) {
        throw const OfflineOfficeException('OFFLINE_TOO_LARGE');
      }
      final bytes = await source.readAsBytes();
      final ext = source.path.split('.').last.toLowerCase();
      if (_isOle(bytes)) {
        throw OfflineOfficeException(
          ext == 'doc' || ext == 'xls' || ext == 'ppt'
              ? 'OFFLINE_LEGACY_FORMAT'
              : 'OFFLINE_ENCRYPTED',
        );
      }
      final parsed = await Isolate.run<Map<String, Object?>>(
        () => parseOfficeInWorker(<String, Object?>{
          'extension': ext,
          'bytes': bytes,
        }),
      );
      if (parsed['kind'] == 'error') {
        throw OfflineOfficeException(parsed['code']! as String);
      }
      final allText = _parsedText(parsed);
      final needsFallback = allText.any(_needsFallback);
      final fallback = needsFallback
          ? await _loadSystemFallback(allText)
          : null;
      final mixedCjkRtl = allText.any(
        (text) => _containsArabic(text) && _containsCjk(text),
      );
      if (needsFallback && (fallback == null || mixedCjkRtl)) {
        OfflineOfficeConversionWarnings.record(job.id, 'offlineMissingGlyphs');
      }
      if (parsed['imagesSkipped'] == true) {
        OfflineOfficeConversionWarnings.record(job.id, 'offlineImagesSkipped');
      }
      _checkCancelled(cancel);
      final regular = await rootBundle.load(
        'assets/fonts/NotoSansArabic-Regular.ttf',
      );
      final bold = await rootBundle.load(
        'assets/fonts/NotoSansArabic-Bold.ttf',
      );
      final document = PdfDocument();
      try {
        if (parsed['kind'] == 'rtf') {
          await _renderRtf(
            document,
            (parsed['paragraphs'] as List).cast<Map<String, Object?>>(),
            regular.buffer.asUint8List(),
            bold.buffer.asUint8List(),
            fallback,
            cancel,
            onProgress,
          );
        } else if (parsed['kind'] == 'docx') {
          await _renderDocx(
            document,
            (parsed['blocks'] as List).cast<Map<String, Object?>>(),
            regular.buffer.asUint8List(),
            bold.buffer.asUint8List(),
            fallback,
            cancel,
            onProgress,
          );
        } else if (parsed['kind'] == 'pptx') {
          await _renderPptx(
            document,
            (parsed['slides'] as List).cast<Map<String, Object?>>(),
            (parsed['width'] as num).toDouble(),
            (parsed['height'] as num).toDouble(),
            regular.buffer.asUint8List(),
            bold.buffer.asUint8List(),
            fallback,
            cancel,
            onProgress,
          );
        } else {
          await _renderSheets(
            document,
            (parsed['sheets'] as List).cast<Map<String, Object?>>(),
            regular.buffer.asUint8List(),
            bold.buffer.asUint8List(),
            fallback,
            cancel,
            onProgress,
          );
        }
        _checkCancelled(cancel);
        await output.parent.create(recursive: true);
        await temporary.writeAsBytes(await document.save(), flush: true);
        _checkCancelled(cancel);
        if (await output.exists()) await output.delete();
        await temporary.rename(output.path);
        published = true;
        _checkCancelled(cancel);
        onProgress(1);
        return output;
      } finally {
        document.dispose();
      }
    } catch (error) {
      if (await temporary.exists()) await temporary.delete();
      if (published && await output.exists()) {
        await output.delete();
      }
      OfflineOfficeConversionWarnings.clear(job.id);
      if (error is OfflineOfficeException ||
          error is ConversionCancelledException) {
        rethrow;
      }
      throw const OfflineOfficeException('OFFLINE_CORRUPT');
    }
  }

  static void _checkCancelled(CancelToken cancel) {
    if (cancel.isCancelled) throw const ConversionCancelledException();
  }

  static bool _isOle(List<int> bytes) =>
      bytes.length >= 8 &&
      const [
        0xD0,
        0xCF,
        0x11,
        0xE0,
        0xA1,
        0xB1,
        0x1A,
        0xE1,
      ].asMap().entries.every((entry) => bytes[entry.key] == entry.value);

  Future<void> _renderRtf(
    PdfDocument document,
    List<Map<String, Object?>> paragraphs,
    List<int> regularBytes,
    List<int> boldBytes,
    PdfFont? fallback,
    CancelToken cancel,
    void Function(double) progress,
  ) async {
    final regular = PdfTrueTypeFont(regularBytes, 10);
    final bold = PdfTrueTypeFont(boldBytes, 10);
    final boldItalic = PdfTrueTypeFont(
      boldBytes,
      10,
      style: PdfFontStyle.italic,
    );
    final boldUnderline = PdfTrueTypeFont(
      boldBytes,
      10,
      style: PdfFontStyle.underline,
    );
    final boldItalicUnderline = PdfTrueTypeFont(
      boldBytes,
      10,
      multiStyle: const [PdfFontStyle.italic, PdfFontStyle.underline],
    );
    final italic = PdfTrueTypeFont(
      regularBytes,
      10,
      style: PdfFontStyle.italic,
    );
    final underline = PdfTrueTypeFont(
      regularBytes,
      10,
      style: PdfFontStyle.underline,
    );
    final italicUnderline = PdfTrueTypeFont(
      regularBytes,
      10,
      multiStyle: const [PdfFontStyle.italic, PdfFontStyle.underline],
    );
    var page = document.pages.add();
    var y = 36.0;
    final pageHeight = page.getClientSize().height;
    for (var i = 0; i < paragraphs.length; i++) {
      _checkCancelled(cancel);
      final paragraph = paragraphs[i];
      final text = paragraph['text'] as String;
      if (text.trim().isNotEmpty) {
        final isRtl = _containsArabic(text);
        final isBold = paragraph['bold'] == true;
        final isItalic = paragraph['italic'] == true;
        final isUnderline = paragraph['underline'] == true;
        final font = fallback != null && _needsFallback(text) && !isRtl
            ? fallback
            : isBold && isItalic && isUnderline
            ? boldItalicUnderline
            : isBold && isItalic
            ? boldItalic
            : isBold && isUnderline
            ? boldUnderline
            : isBold
            ? bold
            : isItalic && isUnderline
            ? italicUnderline
            : isItalic
            ? italic
            : isUnderline
            ? underline
            : regular;
        final format = PdfStringFormat(
          alignment: isRtl ? PdfTextAlignment.right : PdfTextAlignment.left,
          textDirection: isRtl
              ? PdfTextDirection.rightToLeft
              : PdfTextDirection.leftToRight,
        );
        final element = PdfTextElement(text: text, font: font, format: format);
        final result = element.draw(
          page: page,
          bounds: Rect.fromLTWH(36, y, page.getClientSize().width - 72, 720),
          format: PdfLayoutFormat(layoutType: PdfLayoutType.paginate),
        );
        if (result != null) page = result.page;
        y = (result?.bounds.bottom ?? y + 16) + 8;
        if (y > pageHeight - 36 && i < paragraphs.length - 1) {
          page = document.pages.add();
          y = 36;
        }
      }
      progress((i + 1) / paragraphs.length);
      await Future<void>.delayed(Duration.zero);
    }
    if (paragraphs.isEmpty) {
      throw const OfflineOfficeException('OFFLINE_CORRUPT');
    }
  }

  Future<void> _renderSheets(
    PdfDocument document,
    List<Map<String, Object?>> sheets,
    List<int> regularBytes,
    List<int> boldBytes,
    PdfFont? fallback,
    CancelToken cancel,
    void Function(double) progress,
  ) async {
    final regular = PdfTrueTypeFont(regularBytes, 8);
    final bold = PdfTrueTypeFont(boldBytes, 9, style: PdfFontStyle.bold);
    document.pageSettings.orientation = PdfPageOrientation.landscape;
    final pages = <({int sheet, int row, int col})>[];
    for (var si = 0; si < sheets.length; si++) {
      final rows = (sheets[si]['rows'] as List).cast<List<String>>();
      final cols = rows.fold<int>(
        0,
        (max, row) => row.length > max ? row.length : max,
      );
      for (var col = 0; col < cols; col += 5) {
        for (var row = 0; row < rows.length; row += 34) {
          pages.add((sheet: si, row: row, col: col));
        }
      }
    }
    if (pages.isEmpty) throw const OfflineOfficeException('OFFLINE_CORRUPT');
    for (var pi = 0; pi < pages.length; pi++) {
      _checkCancelled(cancel);
      final part = pages[pi];
      final sheet = sheets[part.sheet];
      final rows = (sheet['rows'] as List).cast<List<String>>();
      final page = document.pages.add();
      final name = sheet['name'] as String;
      page.graphics.drawString(
        '$name  (rows ${part.row + 1}–${(part.row + 34).clamp(1, rows.length)})',
        bold,
        bounds: const Rect.fromLTWH(24, 18, 790, 18),
      );
      final endColumn = (part.col + 5).clamp(
        0,
        rows.fold<int>(0, (m, r) => r.length > m ? r.length : m),
      );
      var y = 42.0;
      if (part.row > 0 && rows.isNotEmpty) {
        final repeatedHeader = rows.first
            .skip(part.col)
            .take(5)
            .map(
              (value) =>
                  value.length > 26 ? '${value.substring(0, 25)}…' : value,
            )
            .join('   |   ');
        page.graphics.drawString(
          repeatedHeader,
          bold,
          bounds: Rect.fromLTWH(24, y, 790, 14),
        );
        y += 15;
      }
      for (var ri = part.row; ri < rows.length && ri < part.row + 34; ri++) {
        _checkCancelled(cancel);
        final values = rows[ri];
        final cells = <String>[];
        for (var ci = part.col; ci < endColumn; ci++) {
          final value = ci < values.length ? values[ci] : '';
          cells.add(value.length > 26 ? '${value.substring(0, 25)}…' : value);
        }
        final rowText = cells.join('   |   ');
        final isRtl = _containsArabic(rowText);
        page.graphics.drawString(
          rowText,
          fallback != null && cells.any(_needsFallback) && !isRtl
              ? fallback
              : part.row == 0 && ri == 0
              ? bold
              : regular,
          bounds: Rect.fromLTWH(24, y, 790, 14),
          format: PdfStringFormat(
            alignment: isRtl ? PdfTextAlignment.right : PdfTextAlignment.left,
            textDirection: isRtl
                ? PdfTextDirection.rightToLeft
                : PdfTextDirection.leftToRight,
          ),
        );
        y += 15;
      }
      progress((pi + 1) / pages.length);
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> _renderDocx(
    PdfDocument document,
    List<Map<String, Object?>> blocks,
    List<int> regularBytes,
    List<int> boldBytes,
    PdfFont? fallback,
    CancelToken cancel,
    void Function(double) progress,
  ) async {
    if (blocks.isEmpty) throw const OfflineOfficeException('OFFLINE_CORRUPT');
    final regular = PdfTrueTypeFont(regularBytes, 10);
    final bold = PdfTrueTypeFont(boldBytes, 10, style: PdfFontStyle.bold);
    final pageWidth = document.pageSettings.size.width;
    final pageHeight = document.pageSettings.size.height;
    final totalUnits = blocks.fold<int>(
      0,
      (count, block) =>
          count +
          (block['type'] == 'table'
              ? ((block['rows'] as List).isEmpty
                    ? 1
                    : (block['rows'] as List).length)
              : 1),
    );
    var completedUnits = 0;
    var page = document.pages.add();
    var y = 36.0;
    for (var index = 0; index < blocks.length; index++) {
      _checkCancelled(cancel);
      final block = blocks[index];
      switch (block['type']) {
        case 'paragraph':
          final text = block['text'] as String;
          if (text.trim().isEmpty) break;
          final heading = block['heading'] as int;
          final runs = (block['runs'] as List).cast<Map<String, Object?>>();
          final isBold = heading > 0 || runs.any((run) => run['bold'] == true);
          final isItalic =
              runs.isNotEmpty && runs.every((run) => run['italic'] == true);
          final isUnderline =
              runs.isNotEmpty && runs.every((run) => run['underline'] == true);
          final fontSize = heading > 0 ? (20 - heading).toDouble() : 10.0;
          final font =
              fallback != null && _needsFallback(text) && block['rtl'] != true
              ? fallback
              : isBold && isItalic
              ? PdfTrueTypeFont(boldBytes, fontSize, style: PdfFontStyle.italic)
              : isBold
              ? PdfTrueTypeFont(boldBytes, fontSize)
              : isItalic && isUnderline
              ? PdfTrueTypeFont(
                  regularBytes,
                  fontSize,
                  multiStyle: const [
                    PdfFontStyle.italic,
                    PdfFontStyle.underline,
                  ],
                )
              : isItalic
              ? PdfTrueTypeFont(
                  regularBytes,
                  fontSize,
                  style: PdfFontStyle.italic,
                )
              : isUnderline
              ? PdfTrueTypeFont(
                  regularBytes,
                  fontSize,
                  style: PdfFontStyle.underline,
                )
              : heading > 0
              ? PdfTrueTypeFont(boldBytes, fontSize)
              : regular;
          final displayText = block['list'] == true ? '- $text' : text;
          final rtl = block['rtl'] == true;
          final result =
              PdfTextElement(
                text: displayText,
                font: font,
                format: PdfStringFormat(
                  alignment: rtl
                      ? PdfTextAlignment.right
                      : PdfTextAlignment.left,
                  textDirection: rtl
                      ? PdfTextDirection.rightToLeft
                      : PdfTextDirection.leftToRight,
                ),
              ).draw(
                page: page,
                bounds: Rect.fromLTWH(
                  36,
                  y,
                  pageWidth - 72,
                  pageHeight - y - 36,
                ),
                format: PdfLayoutFormat(layoutType: PdfLayoutType.paginate),
              );
          if (result != null) {
            page = result.page;
            y = result.bounds.bottom + (heading > 0 ? 12 : 7);
          }
          if (y > pageHeight - 48 && index < blocks.length - 1) {
            page = document.pages.add();
            y = 36;
          }
        case 'table':
          for (final row in (block['rows'] as List).cast<List<String>>()) {
            _checkCancelled(cancel);
            if (y > pageHeight - 48) {
              page = document.pages.add();
              y = 36;
            }
            final line = row
                .map((cell) => cell.replaceAll('\n', ' '))
                .join('  |  ');
            final rtl = _containsArabic(line);
            final result =
                PdfTextElement(
                  text: line,
                  font: regular,
                  format: PdfStringFormat(
                    alignment: rtl
                        ? PdfTextAlignment.right
                        : PdfTextAlignment.left,
                    textDirection: rtl
                        ? PdfTextDirection.rightToLeft
                        : PdfTextDirection.leftToRight,
                  ),
                ).draw(
                  page: page,
                  bounds: Rect.fromLTWH(
                    36,
                    y,
                    pageWidth - 72,
                    pageHeight - y - 36,
                  ),
                  format: PdfLayoutFormat(layoutType: PdfLayoutType.paginate),
                );
            if (result != null) {
              page = result.page;
              y = result.bounds.bottom + 3;
            }
            completedUnits++;
            progress(completedUnits / totalUnits);
            await Future<void>.delayed(Duration.zero);
          }
          if ((block['rows'] as List).isEmpty) {
            completedUnits++;
            progress(completedUnits / totalUnits);
          }
          y += 8;
        case 'image':
          final image = PdfBitmap((block['bytes'] as List).cast<int>());
          final aspectRatio = image.width / image.height;
          var width = pageWidth - 72;
          var height = width / aspectRatio;
          if (height > 300) {
            height = 300;
            width = height * aspectRatio;
          }
          if (y + height > pageHeight - 36) {
            page = document.pages.add();
            y = 36;
          }
          page.graphics.drawImage(image, Rect.fromLTWH(36, y, width, height));
          y += height + 12;
      }
      if (block['type'] != 'table') {
        completedUnits++;
        progress(completedUnits / totalUnits);
      }
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> _renderPptx(
    PdfDocument document,
    List<Map<String, Object?>> slides,
    double slideWidth,
    double slideHeight,
    List<int> regularBytes,
    List<int> boldBytes,
    PdfFont? fallback,
    CancelToken cancel,
    void Function(double) progress,
  ) async {
    if (slides.isEmpty || slideWidth <= 0 || slideHeight <= 0) {
      throw const OfflineOfficeException('OFFLINE_CORRUPT');
    }
    document.pageSettings.size = Size(slideWidth, slideHeight);
    document.pageSettings.orientation = slideWidth > slideHeight
        ? PdfPageOrientation.landscape
        : PdfPageOrientation.portrait;
    final regular = PdfTrueTypeFont(regularBytes, 12);
    final bold = PdfTrueTypeFont(boldBytes, 12, style: PdfFontStyle.bold);
    for (var slideIndex = 0; slideIndex < slides.length; slideIndex++) {
      _checkCancelled(cancel);
      final page = document.pages.add();
      final blocks = (slides[slideIndex]['blocks'] as List)
          .cast<Map<String, Object?>>();
      for (final block in blocks) {
        _checkCancelled(cancel);
        final left = ((block['x'] as num?)?.toDouble() ?? 36)
            .clamp(0.0, slideWidth - 1)
            .toDouble();
        final top = ((block['y'] as num?)?.toDouble() ?? 36)
            .clamp(0.0, slideHeight - 1)
            .toDouble();
        final width = ((block['width'] as num?)?.toDouble() ?? slideWidth - 72)
            .clamp(1.0, slideWidth - left)
            .toDouble();
        final height = ((block['height'] as num?)?.toDouble() ?? 36)
            .clamp(1.0, slideHeight - top)
            .toDouble();
        if (block['type'] == 'image') {
          try {
            final image = PdfBitmap((block['bytes'] as List).cast<int>());
            final scale = math.min(width / image.width, height / image.height);
            final drawWidth = image.width * scale;
            final drawHeight = image.height * scale;
            page.graphics.drawImage(
              image,
              Rect.fromLTWH(
                left + (width - drawWidth) / 2,
                top + (height - drawHeight) / 2,
                drawWidth,
                drawHeight,
              ),
            );
          } catch (_) {
            throw const OfflineOfficeException('OFFLINE_CORRUPT');
          }
        } else if (block['type'] == 'table') {
          final rows = (block['rows'] as List).cast<List<String>>();
          final text = rows.map((row) => row.join('  |  ')).join('\n');
          _drawSlideText(page, text, regular, left, top, width, height);
        } else if (block['type'] == 'text') {
          final paragraphs = (block['paragraphs'] as List)
              .cast<Map<String, Object?>>();
          if (paragraphs.isNotEmpty) {
            final lineHeight = height / paragraphs.length;
            for (
              var paragraphIndex = 0;
              paragraphIndex < paragraphs.length;
              paragraphIndex++
            ) {
              final paragraph = paragraphs[paragraphIndex];
              final paragraphText = paragraph['text'] as String;
              final text = paragraph['bullet'] == true
                  ? '• $paragraphText'
                  : paragraphText;
              final rtl =
                  paragraph['rtl'] == true || _containsArabic(paragraphText);
              final isTitleParagraph =
                  block['title'] == true && paragraphIndex == 0;
              final isBold = isTitleParagraph || paragraph['bold'] == true;
              final isItalic = paragraph['italic'] == true;
              final isUnderline = paragraph['underline'] == true;
              final PdfFont paragraphFont;
              if (isTitleParagraph) {
                paragraphFont = PdfTrueTypeFont(boldBytes, 20);
              } else if (isBold && isItalic) {
                paragraphFont = PdfTrueTypeFont(
                  boldBytes,
                  12,
                  style: PdfFontStyle.italic,
                );
              } else if (isBold) {
                paragraphFont = bold;
              } else if (isItalic && isUnderline) {
                paragraphFont = PdfTrueTypeFont(
                  regularBytes,
                  12,
                  multiStyle: const [
                    PdfFontStyle.italic,
                    PdfFontStyle.underline,
                  ],
                );
              } else if (isItalic) {
                paragraphFont = PdfTrueTypeFont(
                  regularBytes,
                  12,
                  style: PdfFontStyle.italic,
                );
              } else if (isUnderline) {
                paragraphFont = PdfTrueTypeFont(
                  regularBytes,
                  12,
                  style: PdfFontStyle.underline,
                );
              } else {
                paragraphFont = regular;
              }
              final paragraphFormat = PdfStringFormat(
                alignment: rtl ? PdfTextAlignment.right : PdfTextAlignment.left,
                textDirection: rtl
                    ? PdfTextDirection.rightToLeft
                    : PdfTextDirection.leftToRight,
              );
              PdfTextElement(
                text: text,
                font: fallback != null && _needsFallback(text) && !rtl
                    ? fallback
                    : paragraphFont,
                format: paragraphFormat,
              ).draw(
                page: page,
                bounds: Rect.fromLTWH(
                  left,
                  top + paragraphIndex * lineHeight,
                  width,
                  math.max(lineHeight, 48),
                ),
                format: PdfLayoutFormat(layoutType: PdfLayoutType.onePage),
              );
            }
          }
        }
        await Future<void>.delayed(Duration.zero);
      }
      progress((slideIndex + 1) / slides.length);
      await Future<void>.delayed(Duration.zero);
    }
  }

  static void _drawSlideText(
    PdfPage page,
    String text,
    PdfFont font,
    double x,
    double y,
    double width,
    double height,
  ) {
    final rtl = _containsArabic(text);
    page.graphics.drawString(
      text,
      font,
      bounds: Rect.fromLTWH(x, y, width, height),
      format: PdfStringFormat(
        alignment: rtl ? PdfTextAlignment.right : PdfTextAlignment.left,
        textDirection: rtl
            ? PdfTextDirection.rightToLeft
            : PdfTextDirection.leftToRight,
      ),
    );
  }

  static bool _containsArabic(String text) =>
      RegExp(r'[\u0600-\u08FF]').hasMatch(text);

  static bool _needsFallback(String text) => text.runes.any(
    (rune) =>
        !(rune >= 0x20 && rune <= 0x7e) &&
        !(rune >= 0x0600 && rune <= 0x08ff) &&
        !(rune >= 0xfb50 && rune <= 0xfeff),
  );

  static List<String> _parsedText(Map<String, Object?> parsed) {
    if (parsed['kind'] == 'pptx') {
      final text = <String>[];
      for (final slide in parsed['slides'] as List) {
        for (final item in (slide as Map)['blocks'] as List) {
          final block = item as Map;
          if (block['type'] == 'text') {
            text.addAll(
              (block['paragraphs'] as List).map(
                (paragraph) => (paragraph as Map)['text'] as String,
              ),
            );
          } else if (block['type'] == 'table') {
            text.addAll(
              (block['rows'] as List).map((row) => (row as List).join(' ')),
            );
          }
        }
      }
      return text;
    }
    if (parsed['kind'] == 'docx') {
      final text = <String>[];
      for (final item in parsed['blocks'] as List) {
        final block = item as Map;
        if (block['type'] == 'paragraph') text.add(block['text'] as String);
        if (block['type'] == 'table') {
          text.addAll(
            (block['rows'] as List).map((row) => (row as List).join(' ')),
          );
        }
      }
      return text;
    }
    if (parsed['kind'] == 'rtf') {
      return (parsed['paragraphs'] as List)
          .map((p) => (p as Map)['text'] as String)
          .toList();
    }
    return (parsed['sheets'] as List)
        .expand((sheet) => (sheet as Map)['rows'] as List)
        .map((row) => (row as List).join(' '))
        .toList();
  }

  static Future<PdfFont?> _loadSystemFallback(List<String> text) async {
    if (!Platform.isAndroid) return null;
    final hasCjk = text.any(
      (value) => value.runes.any(
        (rune) =>
            (rune >= 0x3400 && rune <= 0x9fff) ||
            (rune >= 0x3040 && rune <= 0x30ff) ||
            (rune >= 0xac00 && rune <= 0xd7af),
      ),
    );
    final candidates = hasCjk
        ? ['/system/fonts/NotoSansCJK-Regular.ttc']
        : [
            '/system/fonts/Roboto-Regular.ttf',
            '/system/fonts/NotoSans-Regular.ttf',
          ];
    for (final path in candidates) {
      final file = File(path);
      if (!await file.exists()) continue;
      try {
        return PdfTrueTypeFont(await file.readAsBytes(), 10);
      } catch (_) {
        // TTC collections are not accepted by every Syncfusion PDF version.
      }
    }
    return null;
  }

  static bool _containsCjk(String text) => text.runes.any(
    (rune) =>
        (rune >= 0x3400 && rune <= 0x9fff) ||
        (rune >= 0x3040 && rune <= 0x30ff) ||
        (rune >= 0xac00 && rune <= 0xd7af),
  );
}

class RtfToPdfConverter extends OfflineOfficePdfConverter {
  const RtfToPdfConverter();
}

class ExcelToPdfConverter extends OfflineOfficePdfConverter {
  const ExcelToPdfConverter();
}

class OfflineOfficeConversionWarnings {
  static final Map<String, Set<String>> _warnings = <String, Set<String>>{};

  static void record(String jobId, String code) =>
      _warnings.putIfAbsent(jobId, () => <String>{}).add(code);

  static String? take(String jobId) => _warnings.remove(jobId)?.join('|');

  static void clear(String jobId) => _warnings.remove(jobId);
}

class DocxToPdfConverter extends OfflineOfficePdfConverter {
  const DocxToPdfConverter();
}

class PptxToPdfConverter extends OfflineOfficePdfConverter {
  const PptxToPdfConverter();
}
