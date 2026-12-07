import 'dart:io';

import '../models/conversion_job.dart';

abstract class Converter {
  Future<File> convert(
    ConversionJob job,
    void Function(double) onProgress,
    CancelToken cancel,
  );
}

class ConversionCancelledException implements Exception {
  const ConversionCancelledException();
}
