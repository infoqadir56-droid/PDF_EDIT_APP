import 'dart:io';

enum ConversionStatus { queued, running, done, failed, cancelled }

class CloudConversionDiagnostic {
  const CloudConversionDiagnostic({
    required this.step,
    required this.code,
    required this.exceptionType,
    required this.elapsedMs,
    required this.host,
    this.statusCode,
  });

  final String step;
  final int? statusCode;
  final String code;
  final String exceptionType;
  final int elapsedMs;
  final String host;

  Map<String, Object?> toJson() => {
    'step': step,
    'statusCode': statusCode,
    'code': code,
    'exceptionType': exceptionType,
    'elapsedMs': elapsedMs,
    'host': host,
  };

  factory CloudConversionDiagnostic.fromJson(Map<String, dynamic> json) =>
      CloudConversionDiagnostic(
        step: json['step'] as String? ?? 'unknown',
        statusCode: json['statusCode'] as int?,
        code: json['code'] as String? ?? 'CONVERSION_FAILED',
        exceptionType: json['exceptionType'] as String? ?? 'Exception',
        elapsedMs: json['elapsedMs'] as int? ?? 0,
        host: json['host'] as String? ?? 'unknown',
      );
}

class ConversionJob {
  const ConversionJob({
    required this.id,
    required this.toolId,
    required this.sourceFiles,
    required this.outputPath,
    required this.status,
    required this.progress,
    required this.createdAt,
    this.error,
    this.diagnostic,
    this.warning,
    this.splitCuts,
    this.reduceLevel,
  });

  final String id;
  final String toolId;
  final List<String> sourceFiles;
  final String outputPath;
  final ConversionStatus status;
  final double progress;
  final DateTime createdAt;
  final String? error;
  final CloudConversionDiagnostic? diagnostic;
  final String? warning;
  final List<int>? splitCuts;
  final String? reduceLevel;

  String get outputName => outputPath.split(Platform.pathSeparator).last;

  ConversionJob copyWith({ConversionStatus? status, double? progress, String? error, String? outputPath, CloudConversionDiagnostic? diagnostic, String? warning}) => ConversionJob(
    id: id,
    toolId: toolId,
    sourceFiles: sourceFiles,
    outputPath: outputPath ?? this.outputPath,
    status: status ?? this.status,
    progress: progress ?? this.progress,
    createdAt: createdAt,
    error: error,
    diagnostic: diagnostic ?? this.diagnostic,
    warning: warning ?? this.warning,
    splitCuts: splitCuts,
    reduceLevel: reduceLevel,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'toolId': toolId,
    'sourceFiles': sourceFiles,
    'outputPath': outputPath,
    'status': status.name,
    'progress': progress,
    'createdAt': createdAt.toIso8601String(),
    'error': error,
    'diagnostic': diagnostic?.toJson(),
    'warning': warning,
    'splitCuts': splitCuts,
    'reduceLevel': reduceLevel,
  };

  factory ConversionJob.fromJson(Map<String, dynamic> json) => ConversionJob(
    id: json['id'] as String,
    toolId: json['toolId'] as String,
    sourceFiles: (json['sourceFiles'] as List).cast<String>(),
    outputPath: json['outputPath'] as String,
    status: ConversionStatus.values.firstWhere((s) => s.name == json['status'], orElse: () => ConversionStatus.failed),
    progress: (json['progress'] as num? ?? 0).toDouble(),
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    error: json['error'] as String?,
    diagnostic: json['diagnostic'] is Map<String, dynamic>
        ? CloudConversionDiagnostic.fromJson(json['diagnostic'] as Map<String, dynamic>)
        : null,
    warning: json['warning'] as String?,
    splitCuts: (json['splitCuts'] as List?)?.cast<int>(),
    reduceLevel: json['reduceLevel'] as String?,
  );
}

class CancelToken {
  bool _cancelled = false;
  bool get isCancelled => _cancelled;
  void cancel() => _cancelled = true;
}
