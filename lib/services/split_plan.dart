class SplitPageRange {
  const SplitPageRange(this.start, this.end);

  final int start;
  final int end;
}

class SplitPlan {
  const SplitPlan._();

  static List<SplitPageRange> computeRanges(int pageCount, Set<int> cuts) {
    if (pageCount < 1) return const [];
    final validCuts = cuts.where((cut) => cut > 0 && cut < pageCount).toList()
      ..sort();
    final ranges = <SplitPageRange>[];
    var start = 1;
    for (final cut in validCuts) {
      if (cut < start) continue;
      ranges.add(SplitPageRange(start, cut));
      start = cut + 1;
    }
    ranges.add(SplitPageRange(start, pageCount));
    return ranges;
  }

  static Set<int> cutsForEvery(int interval, int pageCount) {
    if (interval < 1 || pageCount < 2 || interval >= pageCount) return {};
    return {for (var cut = interval; cut < pageCount; cut += interval) cut};
  }

  static String sourceStem(String sourcePath) {
    final name = sourcePath.split(RegExp(r'[/\\]')).last;
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  static String outputFolderName(String sourcePath, {int suffix = 0}) =>
      '${sourceStem(sourcePath)} Split${suffix == 0 ? '' : ' ($suffix)'}';

  static String outputFileName(String sourcePath, int start, int end) =>
      '${sourceStem(sourcePath)}_${start}-$end.pdf';
}
