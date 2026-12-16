import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdf_app_project/models/conversion_job.dart';
import 'package:pdf_app_project/services/converter_registry.dart';
import 'package:pdf_app_project/services/converters/cloudconvert_converter.dart';
import 'package:pdf_app_project/services/converters/offline_office_pdf_converter.dart';
import 'package:pdf_app_project/services/converters/offline_office_parser.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

late Directory temporaryDirectory;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues({
      'cloudConversions.day': today,
      'cloudConversions.count': 2,
    });
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'offline-office-',
    );
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test('RTF parser preserves basic styles and mixed Urdu/English text', () async {
    const rtf =
        r'{\rtf1\ansi Urdu: \u1575? English mixed.\par\b Bold\b0\par\i italic\i0\par\ul underline\ulnone}';
    final parsed = parseOfficeInWorker(<String, Object?>{
      'extension': 'rtf',
      'bytes': Uint8List.fromList(rtf.codeUnits),
    });
    final paragraphs = (parsed['paragraphs'] as List).cast<Map>();
    expect(parsed['kind'], 'rtf');
    expect(paragraphs.first['text'], contains('English'));
    expect(paragraphs.first['text'], contains('ا'));
    expect(paragraphs[1]['bold'], isTrue);
    expect(paragraphs[2]['italic'], isTrue);
    expect(paragraphs[3]['underline'], isTrue);
  });

  test('RTF to PDF writes a readable PDF and reports progress', () async {
    const rtf = r'{\rtf1\ansi Urdu: \u1575? English mixed.\par\b Bold\b0}';
    final source = await _write(
      'sample.rtf',
      Uint8List.fromList(rtf.codeUnits),
    );
    final output =
        '${temporaryDirectory.path}${Platform.pathSeparator}result.pdf';
    var progress = 0.0;
    final converted = await const RtfToPdfConverter().convert(
      _job('rtfPdf', source.path, output),
      (value) => progress = value,
      CancelToken(),
    );
    final bytes = await converted.readAsBytes();
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    final document = PdfDocument(inputBytes: bytes);
    expect(document.pages.count, greaterThanOrEqualTo(1));
    final extracted = PdfTextExtractor(document).extractText();
    expect(extracted, contains('English'));
    expect(extracted.contains('ا') || extracted.contains('\uFE8D'), isTrue);
    document.dispose();
    expect(progress, 1);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getInt('cloudConversions.count'), 2);
  });

  test('XLSX to PDF writes a page per sheet and reports progress', () async {
    final workbook = Excel.createExcel();
    final first = workbook['Sheet1'];
    first.cell(CellIndex.indexByString('A1')).value = TextCellValue('Header');
    first.cell(CellIndex.indexByString('A2')).value = TextCellValue(
      'Urdu: ا English',
    );
    final second = workbook['Sheet2'];
    second.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      'Second sheet',
    );
    final source = await _write('sample.xlsx', workbook.save()!);
    final output =
        '${temporaryDirectory.path}${Platform.pathSeparator}result.pdf';
    var progress = 0.0;
    final converted = await const ExcelToPdfConverter().convert(
      _job('excelPdf', source.path, output),
      (value) => progress = value,
      CancelToken(),
    );
    final document = PdfDocument(inputBytes: await converted.readAsBytes());
    expect(document.pages.count, 2);
    expect(progress, 1);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getInt('cloudConversions.count'), 2);
    document.dispose();
  });

  test(
    'offline routes bypass CloudConvert naming and retain other cloud routes',
    () {
      expect(ConverterRegistry.forTool('rtfPdf'), isA<RtfToPdfConverter>());
      expect(ConverterRegistry.forTool('excelPdf'), isA<ExcelToPdfConverter>());
      expect(CloudConvertNaming.formatsFor('rtfPdf'), isNull);
      expect(CloudConvertNaming.formatsFor('excelPdf'), isNull);
      expect(ConverterRegistry.forTool('wordPdf'), isA<DocxToPdfConverter>());
      expect(CloudConvertNaming.formatsFor('wordPdf'), isNull);
      expect(
        ConverterRegistry.forTool('powerPointPdf'),
        isA<PptxToPdfConverter>(),
      );
      expect(CloudConvertNaming.formatsFor('powerPointPdf'), isNull);
    },
  );

  test('cancelled and invalid inputs leave no partial output', () async {
    final source = await _write(
      'cancel.rtf',
      Uint8List.fromList(r'{\rtf1 cancelled}'.codeUnits),
    );
    final output =
        '${temporaryDirectory.path}${Platform.pathSeparator}cancel.pdf';
    final cancel = CancelToken()..cancel();
    await expectLater(
      const RtfToPdfConverter().convert(
        _job('rtfPdf', source.path, output),
        (_) {},
        cancel,
      ),
      throwsA(isA<ConversionCancelledException>()),
    );
    expect(await File(output).exists(), isFalse);
    expect(await File('$output.partial').exists(), isFalse);

    final renderingSource = await _write(
      'cancel-render.rtf',
      Uint8List.fromList(r'{\rtf1 first\par second}'.codeUnits),
    );
    final duringRender = CancelToken();
    await expectLater(
      const RtfToPdfConverter().convert(
        _job('rtfPdf', renderingSource.path, output),
        (_) => duringRender.cancel(),
        duringRender,
      ),
      throwsA(isA<ConversionCancelledException>()),
    );
    expect(await File(output).exists(), isFalse);
    expect(await File('$output.partial').exists(), isFalse);

    final corrupt = await _write(
      'bad.rtf',
      Uint8List.fromList('not rtf'.codeUnits),
    );
    await expectLater(
      const RtfToPdfConverter().convert(
        _job('rtfPdf', corrupt.path, output),
        (_) {},
        CancelToken(),
      ),
      throwsA(
        isA<OfflineOfficeException>().having(
          (error) => error.code,
          'code',
          'OFFLINE_CORRUPT',
        ),
      ),
    );
    expect(await File('$output.partial').exists(), isFalse);
  });

  test('legacy OLE and corrupt workbook report typed errors', () async {
    final ole = Uint8List.fromList(const [
      0xD0,
      0xCF,
      0x11,
      0xE0,
      0xA1,
      0xB1,
      0x1A,
      0xE1,
    ]);
    final legacy = await _write('legacy.xls', ole);
    await expectLater(
      const ExcelToPdfConverter().convert(
        _job('excelPdf', legacy.path, '${temporaryDirectory.path}/legacy.pdf'),
        (_) {},
        CancelToken(),
      ),
      throwsA(
        isA<OfflineOfficeException>().having(
          (error) => error.code,
          'code',
          'OFFLINE_LEGACY_FORMAT',
        ),
      ),
    );
    final encrypted = await _write('locked.xlsx', ole);
    await expectLater(
      const ExcelToPdfConverter().convert(
        _job(
          'excelPdf',
          encrypted.path,
          '${temporaryDirectory.path}/locked.pdf',
        ),
        (_) {},
        CancelToken(),
      ),
      throwsA(
        isA<OfflineOfficeException>().having(
          (error) => error.code,
          'code',
          'OFFLINE_ENCRYPTED',
        ),
      ),
    );
    final corrupt = await _write('bad.xlsx', Uint8List.fromList([1, 2, 3, 4]));
    await expectLater(
      const ExcelToPdfConverter().convert(
        _job('excelPdf', corrupt.path, '${temporaryDirectory.path}/bad.pdf'),
        (_) {},
        CancelToken(),
      ),
      throwsA(
        isA<OfflineOfficeException>().having(
          (error) => error.code,
          'code',
          'OFFLINE_CORRUPT',
        ),
      ),
    );
  });

  test('offline source size limit is enforced before parsing', () async {
    final source = File('${temporaryDirectory.path}/oversized.rtf');
    final file = await source.open(mode: FileMode.write);
    await file.truncate(offlineOfficeInputLimit + 1);
    await file.close();
    await expectLater(
      const RtfToPdfConverter().convert(
        _job('rtfPdf', source.path, '${temporaryDirectory.path}/oversized.pdf'),
        (_) {},
        CancelToken(),
      ),
      throwsA(
        isA<OfflineOfficeException>().having(
          (error) => error.code,
          'code',
          'OFFLINE_TOO_LARGE',
        ),
      ),
    );
  });
}

ConversionJob _job(String toolId, String source, String output) =>
    ConversionJob(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      toolId: toolId,
      sourceFiles: [source],
      outputPath: output,
      status: ConversionStatus.running,
      progress: 0,
      createdAt: DateTime.now(),
    );

Future<File> _write(String name, List<int> bytes) async {
  final file = File('${temporaryDirectory.path}${Platform.pathSeparator}$name');
  await file.writeAsBytes(bytes);
  return file;
}
