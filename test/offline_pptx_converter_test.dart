import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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
    tempDir = await Directory.systemTemp.createTemp('offline-pptx-');
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('PPTX parser returns slide order, size, text, table and image data', () {
    final parsed = parseOfficeInWorker({
      'extension': 'pptx',
      'bytes': _presentation(includeImage: true),
    });
    expect(parsed['kind'], 'pptx');
    expect(parsed['width'], closeTo(720, 0.01));
    expect(parsed['height'], closeTo(405, 0.01));
    final slides = (parsed['slides'] as List).cast<Map<String, Object?>>();
    expect(slides, hasLength(2));
    final firstBlocks = (slides.first['blocks'] as List)
        .cast<Map<String, Object?>>();
    expect(firstBlocks.first['title'], isTrue);
    expect(firstBlocks.first['paragraphs'], isNotEmpty);
    expect(firstBlocks.any((block) => block['type'] == 'table'), isTrue);
    expect(firstBlocks.any((block) => block['type'] == 'image'), isTrue);
    expect(firstBlocks.first['x'], greaterThan(0));
  });

  test(
    'PPTX to PDF writes one page per slide, RTL text, progress and no cloud use',
    () async {
      final source = await _write(
        'sample.pptx',
        _presentation(includeImage: true),
      );
      final output = '${tempDir.path}${Platform.pathSeparator}sample.pdf';
      var progress = 0.0;
      final result = await const PptxToPdfConverter().convert(
        _job(source.path, output),
        (value) => progress = value,
        CancelToken(),
      );
      final bytes = await result.readAsBytes();
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      final document = PdfDocument(inputBytes: bytes);
      expect(document.pages.count, 2);
      final pageSize = document.pages[0].getClientSize();
      expect(pageSize.width / pageSize.height, closeTo(16 / 9, 0.01));
      final text = PdfTextExtractor(document).extractText();
      expect(text, contains('Presentation title'));
      expect(text, contains('English text'));
      expect(text.contains('اردو') || text.contains('ﺍ'), isTrue);
      expect(text, contains('Cell value'));
      document.dispose();
      expect(progress, 1);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('cloudConversions.count'), 2);
    },
  );

  test(
    'all Convert to PDF office routes are offline; Convert from PDF stays cloud',
    () {
      expect(ConverterRegistry.forTool('wordPdf'), isA<DocxToPdfConverter>());
      expect(ConverterRegistry.forTool('excelPdf'), isA<ExcelToPdfConverter>());
      expect(
        ConverterRegistry.forTool('powerPointPdf'),
        isA<PptxToPdfConverter>(),
      );
      expect(ConverterRegistry.forTool('rtfPdf'), isA<RtfToPdfConverter>());
      for (final tool in [
        'wordPdf',
        'excelPdf',
        'powerPointPdf',
        'rtfPdf',
        'textPdf',
        'markdownPdf',
        'imagesPdf',
      ]) {
        expect(CloudConvertNaming.formatsFor(tool), isNull);
      }
      expect(CloudConvertNaming.formatsFor('pdfPowerPoint'), ('pdf', 'pptx'));
    },
  );

  test(
    'cancelled, corrupt, encrypted, legacy and oversized PPTX leave no PDF',
    () async {
      final source = await _write('cancel.pptx', _presentation());
      final output = '${tempDir.path}${Platform.pathSeparator}out.pdf';
      final cancelled = CancelToken()..cancel();
      await expectLater(
        const PptxToPdfConverter().convert(
          _job(source.path, output),
          (_) {},
          cancelled,
        ),
        throwsA(isA<ConversionCancelledException>()),
      );
      expect(await File(output).exists(), isFalse);
      expect(await File('$output.partial').exists(), isFalse);

      final duringRender = CancelToken();
      await expectLater(
        const PptxToPdfConverter().convert(
          _job(source.path, output),
          (_) => duringRender.cancel(),
          duringRender,
        ),
        throwsA(isA<ConversionCancelledException>()),
      );
      expect(await File(output).exists(), isFalse);
      expect(await File('$output.partial').exists(), isFalse);

      final corrupt = await _write('bad.pptx', Uint8List.fromList([1, 2, 3]));
      await _expectCode(corrupt.path, output, 'OFFLINE_CORRUPT');
      const ole = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
      final encrypted = await _write('locked.pptx', Uint8List.fromList(ole));
      await _expectCode(encrypted.path, output, 'OFFLINE_ENCRYPTED');
      final legacy = await _write('legacy.ppt', Uint8List.fromList(ole));
      await _expectCode(legacy.path, output, 'OFFLINE_LEGACY_FORMAT');
      final oversized = File('${tempDir.path}/large.pptx');
      final handle = await oversized.open(mode: FileMode.write);
      await handle.truncate(offlineOfficeInputLimit + 1);
      await handle.close();
      await _expectCode(oversized.path, output, 'OFFLINE_TOO_LARGE');
      expect(await File(output).exists(), isFalse);
      expect(await File('$output.partial').exists(), isFalse);
    },
  );
}

Future<void> _expectCode(String input, String output, String code) async {
  await expectLater(
    const PptxToPdfConverter().convert(
      _job(input, output),
      (_) {},
      CancelToken(),
    ),
    throwsA(
      isA<OfflineOfficeException>().having((error) => error.code, 'code', code),
    ),
  );
}

ConversionJob _job(String input, String output) => ConversionJob(
  id: DateTime.now().microsecondsSinceEpoch.toString(),
  toolId: 'powerPointPdf',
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

List<int> _presentation({bool includeImage = false}) {
  final archive = Archive();
  const pNs = 'http://schemas.openxmlformats.org/presentationml/2006/main';
  const aNs = 'http://schemas.openxmlformats.org/drawingml/2006/main';
  const rNs =
      'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  final presentation =
      '''<p:presentation xmlns:p="$pNs" xmlns:r="$rNs"><p:sldIdLst><p:sldId id="256" r:id="rId1"/><p:sldId id="257" r:id="rId2"/></p:sldIdLst><p:sldSz cx="9144000" cy="5143500"/></p:presentation>''';
  const presentationRels =
      '''<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide2.xml"/></Relationships>''';
  _add(archive, 'ppt/presentation.xml', utf8.encode(presentation));
  _add(archive, 'ppt/_rels/presentation.xml.rels', utf8.encode(presentationRels));
  _add(
    archive,
    'ppt/slides/slide1.xml',
    utf8.encode(_slideXml(aNs, pNs, rNs, first: true)),
  );
  _add(
    archive,
    'ppt/slides/slide2.xml',
    utf8.encode(_slideXml(aNs, pNs, rNs, first: false)),
  );
  if (includeImage) {
    const slideRels =
        '''<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rIdImage" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="../media/image1.png"/></Relationships>''';
    const onePixelPng =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR4nGNgYAAAAAMAASsJTYQAAAAASUVORK5CYII=';
    _add(archive, 'ppt/slides/_rels/slide1.xml.rels', utf8.encode(slideRels));
    _add(archive, 'ppt/media/image1.png', base64Decode(onePixelPng));
  }
  return ZipEncoder().encode(archive)!;
}

String _slideXml(String aNs, String pNs, String rNs, {required bool first}) {
  final text = first
      ? '<p:sp><p:nvSpPr><p:nvPr><p:ph type="title"/></p:nvPr></p:nvSpPr><p:spPr><a:xfrm><a:off x="457200" y="457200"/><a:ext cx="5486400" cy="914400"/></a:xfrm></p:spPr><p:txBody><a:bodyPr/><a:lstStyle/><a:p><a:pPr/><a:r><a:rPr b="1"/><a:t>Presentation title</a:t></a:r></a:p><a:p><a:pPr rtl="1"><a:buChar char="•"/></a:pPr><a:r><a:rPr/><a:t>اردو English text</a:t></a:r></a:p></p:txBody></p:sp><p:graphicFrame><p:xfrm><p:off x="457200" y="1828800"/><p:ext cx="5486400" cy="914400"/></p:xfrm><a:graphic><a:graphicData><a:tbl><a:tr><a:tc><a:txBody><a:p><a:r><a:t>Cell value</a:t></a:r></a:p></a:txBody></a:tc></a:tr></a:tbl></a:graphicData></a:graphic></p:graphicFrame><p:pic><p:nvPicPr/><p:blipFill><a:blip r:embed="rIdImage"/></p:blipFill><p:spPr><a:xfrm><a:off x="457200" y="3200400"/><a:ext cx="1828800" cy="914400"/></a:xfrm></p:spPr></p:pic>'
      : '<p:sp><p:nvSpPr/><p:spPr><a:xfrm><a:off x="457200" y="457200"/><a:ext cx="5486400" cy="914400"/></a:xfrm></p:spPr><p:txBody><a:bodyPr/><a:lstStyle/><a:p><a:r><a:t>Second slide text</a:t></a:r></a:p></p:txBody></p:sp>';
  return '<p:sld xmlns:p="$pNs" xmlns:a="$aNs" xmlns:r="$rNs"><p:cSld><p:spTree>$text</p:spTree></p:cSld></p:sld>';
}

void _add(Archive archive, String name, List<int> bytes) {
  archive.addFile(ArchiveFile(name, bytes.length, bytes));
}
