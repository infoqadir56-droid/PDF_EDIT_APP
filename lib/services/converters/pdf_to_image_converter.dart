import 'dart:io';
import 'dart:typed_data';

import 'package:pdfx/pdfx.dart' as pdfx;

import '../../models/conversion_job.dart';
import '../converter.dart';

enum PdfImageOutput { jpg, png }

abstract class PdfPageImageDocument {
  int get pageCount;
  Future<Uint8List?> renderPage(int pageNumber, double scale, PdfImageOutput output);
  Future<void> close();
}

typedef PdfPageImageDocumentOpener = Future<PdfPageImageDocument> Function(String path);

class PdfToImageConverter implements Converter {
  const PdfToImageConverter(this.output, {this.openDocument = _openPdfx});
  final PdfImageOutput output;
  final PdfPageImageDocumentOpener openDocument;

  String get extension => output == PdfImageOutput.jpg ? 'jpg' : 'png';

  @override
  Future<File> convert(ConversionJob job, void Function(double) onProgress, CancelToken cancel) async {
    if (job.sourceFiles.length != 1) throw const FormatException('Select one PDF at a time for page images.');
    final source = File(job.sourceFiles.single);
    final sourceName = source.uri.pathSegments.last;
    final dot = sourceName.lastIndexOf('.');
    final stem = dot > 0 ? sourceName.substring(0, dot) : sourceName;
    final document = await openDocument(source.path);
    try {
      final pageCount = document.pageCount;
      if (pageCount < 1) throw const FormatException('The PDF has no pages.');
      final directory = pageCount > 1 ? await _newImagesDirectory(source.parent, stem) : null;
      File? firstOutput;
      try {
        for (var page = 1; page <= pageCount; page++) {
          if (cancel.isCancelled) throw const ConversionCancelledException();
          final bytes = await document.renderPage(page, 2, output);
          if (bytes == null || bytes.isEmpty) throw StateError('Could not render PDF page $page.');
          final file = directory == null
              ? File(job.outputPath)
              : File('${directory.path}${Platform.pathSeparator}$stem-page-${page.toString().padLeft(3, '0')}.$extension');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes, flush: true);
          firstOutput ??= file;
          onProgress(page / pageCount);
        }
      } catch (_) {
        if (directory != null && await directory.exists()) await directory.delete(recursive: true);
        final partial = File(job.outputPath);
        if (await partial.exists()) await partial.delete();
        rethrow;
      }
      return firstOutput!;
    } finally {
      await document.close();
    }
  }

  Future<Directory> _newImagesDirectory(Directory parent, String stem) async {
    var path = '${parent.path}${Platform.pathSeparator}$stem images';
    var suffix = 1;
    while (await Directory(path).exists() || await File(path).exists()) {
      path = '${parent.path}${Platform.pathSeparator}$stem images-($suffix)';
      suffix++;
    }
    return Directory(path)..createSync(recursive: true);
  }

  static Future<PdfPageImageDocument> _openPdfx(String path) async => _PdfxPageImageDocument(await pdfx.PdfDocument.openFile(path));
}

class _PdfxPageImageDocument implements PdfPageImageDocument {
  _PdfxPageImageDocument(this.document);
  final pdfx.PdfDocument document;

  @override
  int get pageCount => document.pagesCount;

  @override
  Future<Uint8List?> renderPage(int pageNumber, double scale, PdfImageOutput output) async {
    final page = await document.getPage(pageNumber);
    try {
      final rendered = await page.render(
        width: page.width * scale,
        height: page.height * scale,
        format: output == PdfImageOutput.jpg ? pdfx.PdfPageImageFormat.jpeg : pdfx.PdfPageImageFormat.png,
      );
      return rendered?.bytes;
    } finally {
      await page.close();
    }
  }

  @override
  Future<void> close() => document.close();
}
