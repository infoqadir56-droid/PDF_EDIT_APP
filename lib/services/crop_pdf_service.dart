import 'dart:io';
import 'dart:isolate';
import 'dart:ui' show Offset, Rect, Size;

import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

/// Reassembles cropped page content into new pages. Page content outside each
/// crop rectangle is clipped by the new page boundary.
class CropPdfService {
  static Future<List<List<double>>> pageSizes(String sourcePath) =>
      Isolate.run(() {
        final document = sf.PdfDocument(
          inputBytes: File(sourcePath).readAsBytesSync(),
        );
        try {
          return List<List<double>>.generate(document.pages.count, (index) {
            final size = document.pages[index].getClientSize();
            return <double>[size.width, size.height];
          });
        } finally {
          document.dispose();
        }
      });

  static Future<String> crop({
    required String sourcePath,
    required String outputPath,
    required List<Rect> cropRects,
  }) {
    final coordinates = cropRects
        .map((rect) => <double>[rect.left, rect.top, rect.width, rect.height])
        .toList(growable: false);
    return Isolate.run(() => _cropWorker(sourcePath, outputPath, coordinates));
  }
}

String _cropWorker(
  String sourcePath,
  String outputPath,
  List<List<double>> cropRects,
) {
  final source = sf.PdfDocument(inputBytes: File(sourcePath).readAsBytesSync());
  final output = sf.PdfDocument();
  try {
    if (source.pages.count != cropRects.length || cropRects.isEmpty) {
      throw const FormatException('Crop selection does not match the PDF.');
    }
    // Preserve visible annotation appearances in the page content before
    // reassembling templates. Interactive annotation behavior is not retained.
    for (var pageIndex = 0; pageIndex < source.pages.count; pageIndex++) {
      final annotations = source.pages[pageIndex].annotations;
      for (
        var annotationIndex = 0;
        annotationIndex < annotations.count;
        annotationIndex++
      ) {
        annotations[annotationIndex].flatten();
      }
    }
    source.saveSync();
    for (var i = 0; i < cropRects.length; i++) {
      final sourcePage = source.pages[i];
      final values = cropRects[i];
      final crop = Rect.fromLTWH(values[0], values[1], values[2], values[3]);
      final sourceSize = sourcePage.getClientSize();
      final left = crop.left.clamp(0.0, sourceSize.width).toDouble();
      final top = crop.top.clamp(0.0, sourceSize.height).toDouble();
      final right = crop.right.clamp(left, sourceSize.width).toDouble();
      final bottom = crop.bottom.clamp(top, sourceSize.height).toDouble();
      final cropSize = Size(right - left, bottom - top);
      if (cropSize.width <= 0 || cropSize.height <= 0) {
        throw const FormatException('Crop area is too small.');
      }
      output.pageSettings
        ..size = cropSize
        ..rotate = sf.PdfPageRotateAngle.rotateAngle0;
      final target = output.pages.add();
      target.graphics.drawPdfTemplate(
        sourcePage.createTemplate(),
        Offset(-left, -top),
        sourceSize,
      );
    }
    File(outputPath).writeAsBytesSync(output.saveSync(), flush: true);
    return outputPath;
  } finally {
    source.dispose();
    output.dispose();
  }
}
