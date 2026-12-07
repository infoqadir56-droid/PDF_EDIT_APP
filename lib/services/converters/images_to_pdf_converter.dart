import 'dart:io';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../models/conversion_job.dart';
import '../converter.dart';

class ImagesToPdfConverter implements Converter {
  const ImagesToPdfConverter();

  @override
  Future<File> convert(
    ConversionJob job,
    void Function(double) onProgress,
    CancelToken cancel,
  ) async {
    if (job.sourceFiles.isEmpty) throw const FormatException('Select at least one image.');
    final document = pw.Document();
    for (var index = 0; index < job.sourceFiles.length; index++) {
      if (cancel.isCancelled) throw const ConversionCancelledException();
      final bytes = await File(job.sourceFiles[index]).readAsBytes();
      final image = pw.MemoryImage(bytes);
      document.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
      ));
      onProgress((index + 1) / job.sourceFiles.length);
    }
    if (cancel.isCancelled) throw const ConversionCancelledException();
    final output = File(job.outputPath);
    await output.parent.create(recursive: true);
    await output.writeAsBytes(await document.save(), flush: true);
    return output;
  }
}
