import 'dart:io';

enum ConversionStatus { queued, running, done, failed, cancelled }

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
  });

  final String id;
  final String toolId;
  final List<String> sourceFiles;
  final String outputPath;
  final ConversionStatus status;
  final double progress;
  final DateTime createdAt;
  final String? error;

  String get outputName => outputPath.split(Platform.pathSeparator).last;

  ConversionJob copyWith({ConversionStatus? status, double? progress, String? error, String? outputPath}) => ConversionJob(
    id: id,
    toolId: toolId,
    sourceFiles: sourceFiles,
    outputPath: outputPath ?? this.outputPath,
    status: status ?? this.status,
    progress: progress ?? this.progress,
    createdAt: createdAt,
    error: error,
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
  );
}

class CancelToken {
  bool _cancelled = false;
  bool get isCancelled => _cancelled;
  void cancel() => _cancelled = true;
}
