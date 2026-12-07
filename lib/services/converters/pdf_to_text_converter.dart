import 'dart:convert';
import 'dart:io';

import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

import '../../models/conversion_job.dart';
import '../converter.dart';

class PdfToTextConverter implements Converter {
  const PdfToTextConverter();

  @override
  Future<File> convert(ConversionJob job, void Function(double) onProgress, CancelToken cancel) async {
    if (job.sourceFiles.isEmpty) throw const FormatException('Select a PDF file.');
    final output = File(job.outputPath);
    await output.parent.create(recursive: true);
    final result = StringBuffer();
    for (var fileIndex = 0; fileIndex < job.sourceFiles.length; fileIndex++) {
      if (cancel.isCancelled) throw const ConversionCancelledException();
      final input = await File(job.sourceFiles[fileIndex]).readAsBytes();
      final document = sf.PdfDocument(inputBytes: input);
      try {
        final pageCount = document.pages.count;
        final extractor = sf.PdfTextExtractor(document);
        var textFound = false;
        for (var pageIndex = 0; pageIndex < pageCount; pageIndex++) {
          if (cancel.isCancelled) throw const ConversionCancelledException();
          final pageText = extractor.extractText(startPageIndex: pageIndex, endPageIndex: pageIndex);
          if (pageText.trim().isNotEmpty) textFound = true;
          result.writeln(pageText);
          onProgress((fileIndex + (pageIndex + 1) / pageCount) / job.sourceFiles.length);
        }
        if (!textFound) throw const FormatException('This PDF has no selectable text. Try OCR to recognize text in scanned pages.');
        if (job.sourceFiles.length > 1) result.writeln('\n\n');
      } finally {
        document.dispose();
      }
    }
    if (cancel.isCancelled) throw const ConversionCancelledException();
    await output.writeAsString(result.toString(), encoding: utf8, flush: true);
    return output;
  }
}
