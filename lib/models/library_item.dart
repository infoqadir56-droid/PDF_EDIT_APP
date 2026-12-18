import 'conversion_job.dart';

class LibraryItem {
  const LibraryItem({required this.id, required this.name, required this.path,
    required this.kind, required this.addedAt, this.isFavorite = false,
    this.isRecent = true, this.jobId, this.jobStatus, this.error,
    this.diagnostic, this.progress = 0, this.itemCount});
  final int? itemCount;
  final String id, name, path, kind;
  final DateTime addedAt;
  final bool isFavorite;
  final bool isRecent;
  final String? jobId, jobStatus, error;
  final CloudConversionDiagnostic? diagnostic;
  final double progress;

  LibraryItem copyWith({DateTime? addedAt, bool? isFavorite, bool? isRecent,
    String? kind, String? jobStatus, double? progress, String? name, String? path,
    String? jobId, String? error, bool clearError = false,
    CloudConversionDiagnostic? diagnostic, int? itemCount}) => LibraryItem(
    id: id, name: name ?? this.name, path: path ?? this.path, kind: kind ?? this.kind,
    addedAt: addedAt ?? this.addedAt, isFavorite: isFavorite ?? this.isFavorite,
    isRecent: isRecent ?? this.isRecent, jobId: jobId ?? this.jobId,
    jobStatus: jobStatus ?? this.jobStatus, error: clearError ? null : error ?? this.error,
    diagnostic: diagnostic ?? this.diagnostic,
    progress: progress ?? this.progress, itemCount: itemCount ?? this.itemCount);

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'path': path,
    'kind': kind, 'addedAt': addedAt.toIso8601String(), 'isFavorite': isFavorite,
    'isRecent': isRecent, 'jobId': jobId, 'jobStatus': jobStatus,
    'progress': progress, 'error': error, 'diagnostic': diagnostic?.toJson(),
    'itemCount': itemCount};
  factory LibraryItem.fromJson(Map<String, dynamic> json) => LibraryItem(
    id: json['id'] as String, name: json['name'] as String,
    path: json['path'] as String, kind: json['kind'] as String,
    addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ?? DateTime.now(),
    isFavorite: json['isFavorite'] as bool? ?? false,
    isRecent: json['isRecent'] as bool? ?? true,
    jobId: json['jobId'] as String?, jobStatus: json['jobStatus'] as String?,
    progress: (json['progress'] as num? ?? 0).toDouble(), error: json['error'] as String?,
    diagnostic: json['diagnostic'] is Map<String, dynamic>
        ? CloudConversionDiagnostic.fromJson(json['diagnostic'] as Map<String, dynamic>)
        : null,
    itemCount: json['itemCount'] as int?);
}
