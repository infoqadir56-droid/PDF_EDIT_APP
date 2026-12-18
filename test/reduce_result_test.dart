import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_app_project/services/reduce_level.dart';
import 'package:pdf_app_project/services/reduce_result.dart';

void main() {
  group('ReduceLevelConfig', () {
    test('maps all levels to their render settings', () {
      expect(ReduceLevelConfig.forLevel(ReduceLevel.high).imageDpi, 96);
      expect(ReduceLevelConfig.forLevel(ReduceLevel.high).jpegQuality, 45);
      expect(ReduceLevelConfig.forLevel(ReduceLevel.medium).imageDpi, 120);
      expect(ReduceLevelConfig.forLevel(ReduceLevel.medium).jpegQuality, 65);
      expect(ReduceLevelConfig.forLevel(ReduceLevel.low).imageDpi, 150);
      expect(ReduceLevelConfig.forLevel(ReduceLevel.low).jpegQuality, 80);
      expect(ReduceLevelConfig.fromName('medium'), ReduceLevel.medium);
      expect(ReduceLevelConfig.fromName(null), ReduceLevel.high);
    });
  });

  group('reduction result helpers', () {
    test('requires at least five percent savings', () {
      expect(isWorthSavingReducedPdf(1000, 950), isTrue);
      expect(isWorthSavingReducedPdf(1000, 951), isFalse);
      expect(isWorthSavingReducedPdf(0, 0), isFalse);
    });

    test('formats the saved percentage text', () {
      expect(percentSmaller(5 * 1024 * 1024, 1792 * 1024), 65);
      expect(
        reduceResultMessage(5 * 1024 * 1024, 1792 * 1024),
        '5.0 MB to 1.8 MB (65% smaller)',
      );
    });

    test('generates collision names in the requested format', () {
      expect(reducedFileName(r'C:\docs\report.pdf'), 'report_reduced.pdf');
      expect(
        reducedFileName(r'C:\docs\report.pdf', suffix: 2),
        'report_reduced (2).pdf',
      );
    });
  });
}
