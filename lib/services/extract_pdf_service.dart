import 'dart:io';
import 'dart:isolate';
import 'dart:ui' show Offset;

import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

/// Writes the selected source pages to a new PDF in ascending page order.
class ExtractPdfService {
  static Future<String> extract({
    required String sourcePath,
    required String outputPath,
    required List<int> pageIndexes,
  }) {
    final orderedIndexes = pageIndexes.toSet().toList()..sort();
    return Isolate.run(
      () => _extractWorker(sourcePath, outputPath, orderedIndexes),
    );
  }
}

String _extractWorker(
  String sourcePath,
  String outputPath,
  List<int> pageIndexes,
) {
  final source = sf.PdfDocument(inputBytes: File(sourcePath).readAsBytesSync());
  final output = sf.PdfDocument();
  try {
    if (pageIndexes.isEmpty) {
      throw const FormatException('Select at least one page to extract.');
    }
    if (pageIndexes.any((index) => index < 0 || index >= source.pages.count)) {
      throw const FormatException('Selected page is outside the PDF.');
    }
    for (final index in pageIndexes) {
      final sourcePage = source.pages[index];
      output.pageSettings
        ..size = sourcePage.size
        ..rotate = sourcePage.rotation;
      final target = output.pages.add();
      target.rotation = sourcePage.rotation;
      target.graphics.drawPdfTemplate(
        sourcePage.createTemplate(),
        Offset.zero,
        sourcePage.size,
      );
    }
    File(outputPath).writeAsBytesSync(output.saveSync(), flush: true);
    return outputPath;
  } finally {
    source.dispose();
    output.dispose();
  }
}
