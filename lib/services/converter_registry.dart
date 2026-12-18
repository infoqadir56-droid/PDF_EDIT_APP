import 'dart:async';
import 'dart:io';

import '../models/conversion_job.dart';
import 'converter.dart';
import 'converters/images_to_pdf_converter.dart';
import 'converters/text_to_pdf_converter.dart';
import 'converters/markdown_to_pdf_converter.dart';
import 'converters/pdf_to_text_converter.dart';
import 'converters/pdf_to_image_converter.dart';
import 'converters/cloudconvert_converter.dart';
import 'converters/offline_office_pdf_converter.dart';
import 'converters/split_converter.dart';
import 'converters/reduce_converter.dart';
import 'converters/zip_converter.dart';

export 'converter.dart';

class SimulatedConverter implements Converter {
  const SimulatedConverter({this.duration = const Duration(seconds: 8)});
  final Duration duration;

  @override
  Future<File> convert(
    ConversionJob job,
    void Function(double) onProgress,
    CancelToken cancel,
  ) async {
    const ticks = 40;
    for (var i = 1; i <= ticks; i++) {
      await Future<void>.delayed(
        Duration(milliseconds: duration.inMilliseconds ~/ ticks),
      );
      if (cancel.isCancelled) throw const ConversionCancelledException();
      onProgress(i / ticks);
    }
    final output = File(job.outputPath);
    await output.parent.create(recursive: true);
    if (cancel.isCancelled) throw const ConversionCancelledException();
    await output.writeAsString(
      'Placeholder output created by the simulated converter.\nSource: ${job.sourceFiles.join(', ')}\n',
    );
    return output;
  }
}

class ConverterRegistry {
  ConverterRegistry._();
  static final Map<String, Converter> _converters = {
    for (final id in _supportedToolIds) id: const SimulatedConverter(),
    'imagesPdf': const ImagesToPdfConverter(),
    'textPdf': const TextToPdfConverter(),
    'markdownPdf': const MarkdownToPdfConverter(),
    'pdfText': const PdfToTextConverter(),
    'pdfJpg': const PdfToImageConverter(PdfImageOutput.jpg),
    'pdfPng': const PdfToImageConverter(PdfImageOutput.png),
    'split': const SplitConverter(),
    'reduce': const ReduceConverter(),
    'zip': const ZipConverter(),
    for (final id in _cloudToolIds) id: CloudConvertConverter(toolId: id),
    'wordPdf': const DocxToPdfConverter(),
    'excelPdf': const ExcelToPdfConverter(),
    'powerPointPdf': const PptxToPdfConverter(),
    'rtfPdf': const RtfToPdfConverter(),
  };
  static const _supportedToolIds = <String>{
    'pdfWord',
    'pdfExcel',
    'pdfPowerPoint',
    'pdfText',
    'pdfRtf',
    'pdfJpg',
    'pdfPng',
    'wordPdf',
    'excelPdf',
    'powerPointPdf',
    'textPdf',
    'rtfPdf',
    'markdownPdf',
    'imagesPdf',
  };
  static const _cloudToolIds = <String>{
    'pdfWord',
    'pdfExcel',
    'pdfPowerPoint',
    'pdfRtf',
    'libraryOfficePdf',
  };

  static Converter? forTool(String toolId) => _converters[toolId];
  static void register(String toolId, Converter converter) =>
      _converters[toolId] = converter;

  static String extensionFor(String toolId) => switch (toolId) {
    'split' => 'split',
    'reduce' => 'reduced',
    'zip' => 'zip',
    'pdfWord' => 'docx',
    'pdfExcel' => 'xlsx',
    'pdfPowerPoint' => 'pptx',
    'pdfText' => 'txt',
    'pdfRtf' => 'rtf',
    'pdfJpg' => 'jpg',
    'pdfPng' => 'png',
    _ => 'pdf',
  };
}
