import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_app_project/services/split_plan.dart';

void main() {
  group('SplitPlan.computeRanges', () {
    test('splits at the selected page boundaries', () {
      final ranges = SplitPlan.computeRanges(4, {2});
      expect(ranges.map((range) => [range.start, range.end]).toList(), [
        [1, 2],
        [3, 4],
      ]);
    });

    test('cuts after every page make single page ranges', () {
      final ranges = SplitPlan.computeRanges(4, SplitPlan.cutsForEvery(1, 4));
      expect(ranges.map((range) => [range.start, range.end]).toList(), [
        [1, 1],
        [2, 2],
        [3, 3],
        [4, 4],
      ]);
    });

    test('handles two and three page documents', () {
      expect(
        SplitPlan.computeRanges(2, {1}).map((r) => [r.start, r.end]).toList(),
        [
          [1, 1],
          [2, 2],
        ],
      );
      expect(
        SplitPlan.computeRanges(3, {
          1,
          2,
        }).map((r) => [r.start, r.end]).toList(),
        [
          [1, 1],
          [2, 2],
          [3, 3],
        ],
      );
    });

    test('ignores cuts outside valid page boundaries', () {
      final ranges = SplitPlan.computeRanges(3, {0, 3, -1});
      expect(ranges.map((range) => [range.start, range.end]).toList(), [
        [1, 3],
      ]);
    });

    test('returns no ranges for an empty document', () {
      expect(SplitPlan.computeRanges(0, {1}), isEmpty);
    });
  });

  group('SplitPlan.cutsForEvery', () {
    test('interval one cuts after every page except the last', () {
      expect(SplitPlan.cutsForEvery(1, 5), {1, 2, 3, 4});
    });

    test('handles interval equal to two-page document length', () {
      expect(SplitPlan.cutsForEvery(2, 2), isEmpty);
      expect(SplitPlan.cutsForEvery(1, 2), {1});
    });

    test('supports odd page counts', () {
      expect(SplitPlan.cutsForEvery(2, 5), {2, 4});
    });

    test('returns no cuts when interval exceeds page count', () {
      expect(SplitPlan.cutsForEvery(6, 5), isEmpty);
      expect(SplitPlan.cutsForEvery(1, 1), isEmpty);
    });
  });

  test('builds split folder and output names from the source stem', () {
    const source = r'C:\library\Quarterly Report.pdf';
    expect(SplitPlan.sourceStem(source), 'Quarterly Report');
    expect(SplitPlan.outputFolderName(source), 'Quarterly Report Split');
    expect(
      SplitPlan.outputFolderName(source, suffix: 2),
      'Quarterly Report Split (2)',
    );
    expect(SplitPlan.outputFileName(source, 1, 3), 'Quarterly Report_1-3.pdf');
  });
}
