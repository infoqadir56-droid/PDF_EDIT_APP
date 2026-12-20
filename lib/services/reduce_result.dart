import 'dart:io';

const minimumReductionRatio = 0.05;

bool isWorthSavingReducedPdf(int originalBytes, int reducedBytes) =>
    originalBytes > 0 &&
    reducedBytes > 0 &&
    reducedBytes <= originalBytes * (1 - minimumReductionRatio);

int percentSmaller(int originalBytes, int reducedBytes) {
  if (originalBytes <= 0 || reducedBytes >= originalBytes) return 0;
  return ((originalBytes - reducedBytes) * 100 / originalBytes).round();
}

String reduceSizeLabel(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  final megabytes = bytes / (1024 * 1024);
  return '${megabytes.toStringAsFixed(1)} MB';
}

String reduceResultMessage(int originalBytes, int reducedBytes) =>
    '${reduceSizeLabel(originalBytes)} to ${reduceSizeLabel(reducedBytes)} '
    '(${percentSmaller(originalBytes, reducedBytes)}% smaller)';

String reducedFileName(String sourcePath, {int suffix = 0}) {
  final basename = sourcePath.split(RegExp(r'[/\\]')).last;
  final dot = basename.lastIndexOf('.');
  final stem = dot > 0 ? basename.substring(0, dot) : basename;
  final safeStem = stem.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
  final suffixText = suffix == 0 ? '' : ' ($suffix)';
  return '${safeStem}_reduced$suffixText.pdf';
}

class ReduceAlreadyOptimizedException implements Exception {
  const ReduceAlreadyOptimizedException();
}
