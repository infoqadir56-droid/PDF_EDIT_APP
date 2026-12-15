import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_app_project/services/converters/cloudconvert_converter.dart';
import 'package:pdf_app_project/services/conversion_strings.dart';

void main() {
  test('CloudConvert progress stays in its allocated phase ranges', () {
    expect(CloudConvertProgress.upload(0, 100), 0);
    expect(CloudConvertProgress.upload(50, 100), 0.2);
    expect(CloudConvertProgress.upload(100, 100), 0.4);
    expect(CloudConvertProgress.conversion(50), 0.65);
    expect(CloudConvertProgress.conversion(150), 0.9);
    expect(CloudConvertProgress.download(50, 100), closeTo(0.95, 1e-12));
    expect(CloudConvertProgress.download(100, 100), 1);
  });

  test('CloudConvert tool mappings produce requested format pairs', () {
    expect(CloudConvertNaming.formatsFor('pdfWord'), ('pdf', 'docx'));
    expect(CloudConvertNaming.formatsFor('excelPdf'), isNull);
    expect(CloudConvertNaming.formatsFor('wordPdf'), isNull);
    expect(
      CloudConvertNaming.formatForLibraryOffice('/tmp/report.xlsx'),
      'xlsx',
    );
    expect(
      CloudConvertNaming.formatForLibraryOffice('/tmp/report.pdf'),
      'unsupported',
    );
    expect(CloudConvertNaming.formatsFor('imagesPdf'), isNull);
  });

  test('Worker errors map to clear retry or validation messages', () {
    expect(
      const CloudConvertApiException('QUOTA_EXCEEDED').toString(),
      contains('quota'),
    );
    expect(
      const CloudConvertApiException('TOO_LARGE').toString(),
      contains('20 MB'),
    );
    expect(
      const CloudConvertApiException('UNSUPPORTED').toString(),
      contains('not supported'),
    );
    expect(
      const CloudConvertApiException('NO_INTERNET').toString(),
      contains('internet'),
    );
    expect(
      const CloudConvertApiException('TIMEOUT').toString(),
      contains('retry'),
    );
  });

  test('Office open failure uses a readable localized message', () {
    final message = ConversionStrings(
      const Locale('en'),
    ).text('officeOpenUnavailable');

    expect(message, contains('No installed app could open'));
    expect(message, isNot('officeOpenUnavailable'));
  });

  test('saved-file fallback is localized in every supported language', () {
    for (final language in [
      'en',
      'nl',
      'fr',
      'de',
      'it',
      'ja',
      'ko',
      'pt',
      'ru',
      'es',
      'zh',
    ]) {
      final strings = ConversionStrings(Locale(language));
      expect(
        strings.text('conversionSavedToFiles'),
        isNot('conversionSavedToFiles'),
      );
      expect(
        strings.text('fileViewerUnavailable'),
        isNot('fileViewerUnavailable'),
      );
      expect(strings.text('shareFile'), isNot('shareFile'));
      expect(strings.text('saveCopy'), isNot('saveCopy'));
    }
  });
}
