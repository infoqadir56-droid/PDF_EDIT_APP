import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_app_project/services/zip_archive_utils.dart';

void main() {
  test('uses the first file name for the zip output', () {
    expect(zipOutputName(r'C:\docs\report (1).xlsx'), 'report (1).zip');
  });

  test('renames duplicate archive entry basenames', () {
    expect(
      uniqueZipEntryNames([r'C:\a\report.pdf', r'C:\b\report.pdf', r'C:\c\report.pdf']),
      ['report.pdf', 'report (1).pdf', 'report (2).pdf'],
    );
  });

  test('stores formats that are already compressed', () {
    for (final extension in ['jpg', 'png', 'webp', 'mp4', 'zip', 'docx', 'xlsx', 'pptx', 'pdf']) {
      expect(zipShouldStore('file.$extension'), isTrue);
    }
    expect(zipShouldStore('file.txt'), isFalse);
  });

  test('formats the entry count', () {
    expect(zipEntryCountText(1), '1 item');
    expect(zipEntryCountText(3), '3 items');
  });

  test('cleans extracted-file cache folders', () async {
    final temporary = await Directory.systemTemp.createTemp('zip_cache_test_');
    final cache = Directory('${temporary.path}${Platform.pathSeparator}paper_zip_extracts');
    await Directory('${cache.path}${Platform.pathSeparator}one').create(recursive: true);
    await File('${cache.path}${Platform.pathSeparator}one${Platform.pathSeparator}entry.pdf').writeAsString('x');
    await cleanZipTempCache(temporary.path);
    expect(await cache.exists(), isFalse);
    await temporary.delete(recursive: true);
  });
}
