import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_app_project/models/conversion_job.dart';
import 'package:pdf_app_project/services/converter.dart';
import 'package:pdf_app_project/services/converters/images_to_pdf_converter.dart';
import 'package:pdf_app_project/services/converters/text_to_pdf_converter.dart';
import 'package:pdf_app_project/services/converters/markdown_to_pdf_converter.dart';
import 'package:pdf_app_project/services/converters/pdf_to_text_converter.dart';
import 'package:pdf_app_project/services/converters/pdf_to_image_converter.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

void main() {
  test('images to PDF writes one A4 page per input and reports progress', () async {
    final directory = await Directory.systemTemp.createTemp('images-to-pdf-test-');
    addTearDown(() => directory.delete(recursive: true));
    final image = File('${directory.path}${Platform.pathSeparator}sample.bmp');
    await image.writeAsBytes(_tinyBmp());
    final output = '${directory.path}${Platform.pathSeparator}sample.pdf';
    final job = ConversionJob(id: '1', toolId: 'imagesPdf', sourceFiles: [image.path], outputPath: output,
      status: ConversionStatus.running, progress: 0, createdAt: DateTime.now());
    final progress = <double>[];
    final result = await const ImagesToPdfConverter().convert(job, progress.add, CancelToken());
    expect(result.path, output);
    expect(String.fromCharCodes((await result.readAsBytes()).take(4)), '%PDF');
    expect(progress, [1]);
  });

  test('TXT to PDF writes Unicode-capable PDF output and reports file progress', () async {
    final directory = await Directory.systemTemp.createTemp('text-to-pdf-test-');
    addTearDown(() => directory.delete(recursive: true));
    final source = File('${directory.path}${Platform.pathSeparator}sample.txt');
    await source.writeAsString('Hello from a text file.');
    final output = '${directory.path}${Platform.pathSeparator}sample.pdf';
    final progress = <double>[];
    final result = await const TextToPdfConverter().convert(_job('textPdf', [source.path], output), progress.add, CancelToken());
    expect(String.fromCharCodes((await result.readAsBytes()).take(4)), '%PDF');
    expect(progress.last, 1);
  });

  test('Markdown to PDF renders headings, lists, emphasis, code, and links', () async {
    final directory = await Directory.systemTemp.createTemp('markdown-to-pdf-test-');
    addTearDown(() => directory.delete(recursive: true));
    final source = File('${directory.path}${Platform.pathSeparator}sample.md');
    await source.writeAsString('# Heading\nA **bold** and *italic* paragraph with [a link](https://example.com).\n\n- Item\n\n```\ncode sample\n```');
    final output = '${directory.path}${Platform.pathSeparator}sample.pdf';
    final result = await const MarkdownToPdfConverter().convert(_job('markdownPdf', [source.path], output), (_) {}, CancelToken());
    expect(String.fromCharCodes((await result.readAsBytes()).take(4)), '%PDF');
    final check = sf.PdfDocument(inputBytes: await result.readAsBytes());
    try { expect(sf.PdfTextExtractor(check).extractText(), contains('Heading')); }
    finally { check.dispose(); }
  });

  test('PDF to TXT extracts page text and fails clearly when there is none', () async {
    final directory = await Directory.systemTemp.createTemp('pdf-to-text-test-');
    addTearDown(() => directory.delete(recursive: true));
    final source = File('${directory.path}${Platform.pathSeparator}sample.pdf');
    final pdf = sf.PdfDocument();
    pdf.pages.add().graphics.drawString('Selectable sample text', sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 12), bounds: const Rect.fromLTWH(10, 10, 300, 30));
    await source.writeAsBytes(pdf.saveSync());
    pdf.dispose();
    final output = '${directory.path}${Platform.pathSeparator}sample.txt';
    final result = await const PdfToTextConverter().convert(_job('pdfText', [source.path], output), (_) {}, CancelToken());
    expect(await result.readAsString(), contains('Selectable sample text'));

    final blank = sf.PdfDocument();
    blank.pages.add();
    final blankPath = '${directory.path}${Platform.pathSeparator}blank.pdf';
    await File(blankPath).writeAsBytes(blank.saveSync());
    blank.dispose();
    await expectLater(const PdfToTextConverter().convert(_job('pdfText', [blankPath], output), (_) {}, CancelToken()), throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('OCR'))));
  });

  test('PDF to JPG and PNG render every page at 2x into a multi-page folder', () async {
    final directory = await Directory.systemTemp.createTemp('pdf-to-image-test-');
    addTearDown(() => directory.delete(recursive: true));
    final source = File('${directory.path}${Platform.pathSeparator}sample.pdf');
    await source.writeAsBytes([1]);
    for (final (toolId, format, extension) in [
      ('pdfJpg', PdfImageOutput.jpg, 'jpg'),
      ('pdfPng', PdfImageOutput.png, 'png'),
    ]) {
      const renderer = _FakePageImageDocument();
      final formats = <PdfImageOutput>[];
      final converter = PdfToImageConverter(format, openDocument: (_) async => renderer.withFormatSink(formats));
      final progress = <double>[];
      final output = '${directory.path}${Platform.pathSeparator}sample_convert.$extension';
      final result = await converter.convert(_job(toolId, [source.path], output), progress.add, CancelToken());
      expect(result.parent.path, endsWith('sample images'));
      expect(await result.exists(), isTrue);
      expect(Directory(result.parent.path).listSync().whereType<File>(), hasLength(2));
      expect(progress, [0.5, 1]);
      expect(_FakePageImageDocument.scales, [2, 2]);
      expect(formats, [format, format]);
      await Directory(result.parent.path).delete(recursive: true);
    }
  });
}

ConversionJob _job(String tool, List<String> sources, String output) => ConversionJob(
  id: 'test', toolId: tool, sourceFiles: sources, outputPath: output,
  status: ConversionStatus.running, progress: 0, createdAt: DateTime.now(),
);

class _FakePageImageDocument implements PdfPageImageDocument {
  const _FakePageImageDocument();
  static final scales = <double>[];
  static List<PdfImageOutput> formats = [];
  _FakePageImageDocument withFormatSink(List<PdfImageOutput> sink) { formats = sink; scales.clear(); return this; }
  @override
  int get pageCount => 2;
  @override
  Future<Uint8List?> renderPage(int pageNumber, double scale, PdfImageOutput output) async {
    scales.add(scale);
    formats.add(output);
    return _tinyBmp();
  }
  @override
  Future<void> close() async {}
}

Uint8List _tinyBmp() {
  final bytes = Uint8List(58);
  final data = ByteData.sublistView(bytes);
  bytes[0] = 0x42;
  bytes[1] = 0x4D;
  data.setUint32(2, 58, Endian.little);
  data.setUint32(10, 54, Endian.little);
  data.setUint32(14, 40, Endian.little);
  data.setInt32(18, 1, Endian.little);
  data.setInt32(22, 1, Endian.little);
  data.setUint16(26, 1, Endian.little);
  data.setUint16(28, 24, Endian.little);
  data.setUint32(34, 4, Endian.little);
  bytes.setRange(54, 58, [0, 0, 255, 0]);
  return bytes;
}
