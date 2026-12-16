import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_app_project/models/conversion_job.dart';
import 'package:pdf_app_project/services/converter_registry.dart';
import 'package:pdf_app_project/services/converters/cloudconvert_converter.dart';
import 'package:pdf_app_project/services/converters/offline_office_pdf_converter.dart';
import 'package:pdf_app_project/services/converters/offline_office_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

late Directory tempDir;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    final now = DateTime.now();
    SharedPreferences.setMockInitialValues({
      'cloudConversions.day': '${now.year}-${now.month}-${now.day}',
      'cloudConversions.count': 2,
    });
    tempDir = await Directory.systemTemp.createTemp('offline-docx-');
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test(
    'DOCX worker extracts headings, run styles, lists, tables and images',
    () {
      final parsed = parseOfficeInWorker({
        'extension': 'docx',
        'bytes': _docx(includeImage: true),
      });
      expect(parsed['kind'], 'docx');
      final blocks = (parsed['blocks'] as List).cast<Map<String, Object?>>();
      expect(blocks.first['heading'], 1);
      expect(blocks.first['text'], contains('Urdu ا and English'));
      expect((blocks.first['runs'] as List).first['bold'], isTrue);
      expect(blocks.any((block) => block['list'] == true), isTrue);
      expect(blocks.any((block) => block['type'] == 'table'), isTrue);
      expect(blocks.any((block) => block['type'] == 'image'), isTrue);
    },
  );

  test(
    'DOCX to PDF writes readable pages, reports progress and stays offline',
    () async {
      final source = await _write('sample.docx', _docx(includeImage: true));
      final output = '${tempDir.path}${Platform.pathSeparator}sample.pdf';
      var progress = 0.0;
      final result = await const DocxToPdfConverter().convert(
        _job(source.path, output),
        (value) => progress = value,
        CancelToken(),
      );
      final document = PdfDocument(inputBytes: await result.readAsBytes());
      expect(
        String.fromCharCodes((await result.readAsBytes()).take(5)),
        '%PDF-',
      );
      expect(document.pages.count, greaterThanOrEqualTo(1));
      final text = PdfTextExtractor(document).extractText();
      expect(text, contains('English'));
      expect(text.contains('ا') || text.contains('\uFE8D'), isTrue);
      expect(text, contains('Table cell'));
      document.dispose();
      expect(progress, 1);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('cloudConversions.count'), 2);
    },
  );

  test('DOCX route is offline while PDF to Word remains cloud-backed', () {
    expect(ConverterRegistry.forTool('wordPdf'), isA<DocxToPdfConverter>());
    expect(CloudConvertNaming.formatsFor('wordPdf'), isNull);
    expect(CloudConvertNaming.formatsFor('pdfWord'), ('pdf', 'docx'));
  });

  test(
    'cancel, corrupt, encrypted, legacy and oversized DOCX leave no output',
    () async {
      final source = await _write('cancel.docx', _docx());
      final output = '${tempDir.path}${Platform.pathSeparator}out.pdf';
      final token = CancelToken()..cancel();
      await expectLater(
        const DocxToPdfConverter().convert(
          _job(source.path, output),
          (_) {},
          token,
        ),
        throwsA(isA<ConversionCancelledException>()),
      );
      expect(await File(output).exists(), isFalse);
      expect(await File('$output.partial').exists(), isFalse);

      final duringRender = CancelToken();
      await expectLater(
        const DocxToPdfConverter().convert(
          _job(source.path, output),
          (_) => duringRender.cancel(),
          duringRender,
        ),
        throwsA(isA<ConversionCancelledException>()),
      );
      expect(await File(output).exists(), isFalse);
      expect(await File('$output.partial').exists(), isFalse);

      final corrupt = await _write('bad.docx', Uint8List.fromList([1, 2, 3]));
      await expectLater(
        const DocxToPdfConverter().convert(
          _job(corrupt.path, output),
          (_) {},
          CancelToken(),
        ),
        throwsA(
          isA<OfflineOfficeException>().having(
            (e) => e.code,
            'code',
            'OFFLINE_CORRUPT',
          ),
        ),
      );

      const ole = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
      final encrypted = await _write('locked.docx', Uint8List.fromList(ole));
      await expectLater(
        const DocxToPdfConverter().convert(
          _job(encrypted.path, output),
          (_) {},
          CancelToken(),
        ),
        throwsA(
          isA<OfflineOfficeException>().having(
            (e) => e.code,
            'code',
            'OFFLINE_ENCRYPTED',
          ),
        ),
      );
      final legacy = await _write('legacy.doc', Uint8List.fromList(ole));
      await expectLater(
        const DocxToPdfConverter().convert(
          _job(legacy.path, output),
          (_) {},
          CancelToken(),
        ),
        throwsA(
          isA<OfflineOfficeException>().having(
            (e) => e.code,
            'code',
            'OFFLINE_LEGACY_FORMAT',
          ),
        ),
      );
      final oversized = File('${tempDir.path}/large.docx');
      final handle = await oversized.open(mode: FileMode.write);
      await handle.truncate(offlineOfficeInputLimit + 1);
      await handle.close();
      await expectLater(
        const DocxToPdfConverter().convert(
          _job(oversized.path, output),
          (_) {},
          CancelToken(),
        ),
        throwsA(
          isA<OfflineOfficeException>().having(
            (e) => e.code,
            'code',
            'OFFLINE_TOO_LARGE',
          ),
        ),
      );
      expect(await File(output).exists(), isFalse);
      expect(await File('$output.partial').exists(), isFalse);
    },
  );
}

ConversionJob _job(String input, String output) => ConversionJob(
  id: DateTime.now().microsecondsSinceEpoch.toString(),
  toolId: 'wordPdf',
  sourceFiles: [input],
  outputPath: output,
  status: ConversionStatus.running,
  progress: 0,
  createdAt: DateTime.now(),
);

Future<File> _write(String name, List<int> bytes) async {
  final file = File('${tempDir.path}${Platform.pathSeparator}$name');
  await file.writeAsBytes(bytes);
  return file;
}

List<int> _docx({bool includeImage = false}) {
  final archive = Archive();
  const document =
      '''<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><w:body><w:p><w:pPr><w:pStyle w:val="Heading1"/></w:pPr><w:r><w:rPr><w:b/></w:rPr><w:t>Urdu ا and English</w:t></w:r></w:p><w:p><w:pPr><w:numPr><w:ilvl w:val="0"/><w:numId w:val="1"/></w:numPr></w:pPr><w:r><w:t>List item</w:t></w:r></w:p><w:tbl><w:tr><w:tc><w:p><w:r><w:t>Table cell</w:t></w:r></w:p></w:tc></w:tr></w:tbl><w:p><w:r><w:drawing><a:blip xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" r:embed="rId1"/></w:drawing></w:r></w:p></w:body></w:document>''';
  const rels =
      '''<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/image1.png"/></Relationships>''';
  _add(archive, 'word/document.xml', utf8.encode(document));
  _add(archive, 'word/_rels/document.xml.rels', utf8.encode(rels));
  if (includeImage) {
    const onePixelPng =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR4nGNgYAAAAAMAASsJTYQAAAAASUVORK5CYII=';
    _add(archive, 'word/media/image1.png', base64Decode(onePixelPng));
  }
  return ZipEncoder().encode(archive)!;
}

void _add(Archive archive, String name, List<int> bytes) {
  archive.addFile(ArchiveFile(name, bytes.length, bytes));
}
