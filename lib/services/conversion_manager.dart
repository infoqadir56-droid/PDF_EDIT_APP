import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/conversion_job.dart';
import '../config/app_config.dart';
import 'converter_registry.dart';
import 'conversion_notifications.dart';
import 'converters/cloudconvert_converter.dart';
import 'converters/offline_office_pdf_converter.dart';
import 'reduce_result.dart';
import 'converters/zip_converter.dart';

typedef ConversionTaskCallback = void Function(ConversionJob job);

class ConversionManager extends ChangeNotifier {
  ConversionManager({
    required this.createTaskItem,
    required this.updateTaskItem,
    required this.completeTaskItem,
    required this.removeTaskItem,
    required this.resolveOutputPath,
  });

  static const _storageKey = 'paper.conversion.jobs.v1';
  final ConversionTaskCallback createTaskItem, updateTaskItem, completeTaskItem;
  final Future<void> Function(ConversionJob) removeTaskItem;
  final Future<String> Function(List<String>, String) resolveOutputPath;
  final List<ConversionJob> jobs = [];
  final Map<String, CancelToken> _tokens = {};
  bool _restored = false;

  List<ConversionJob> get activeJobs => jobs.where((job) => job.status == ConversionStatus.queued || job.status == ConversionStatus.running).toList();

  Future<void> restore() async {
    if (_restored) return;
    _restored = true;
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_storageKey);
      if (raw == null) return;
      final restored = (jsonDecode(raw) as List).map((e) => ConversionJob.fromJson(e as Map<String, dynamic>));
      for (var job in restored) {
        if (job.status == ConversionStatus.running || job.status == ConversionStatus.queued) {
          job = job.copyWith(status: ConversionStatus.failed, error: 'The app closed before conversion finished.');
          updateTaskItem(job);
        }
        jobs.add(job);
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<ConversionJob> start(String toolId, List<String> sourceFiles, {Set<int>? splitCuts, String? reduceLevel}) async {
    if (sourceFiles.isEmpty) throw ArgumentError('Select at least one file.');
    final converter = ConverterRegistry.forTool(toolId);
    if (converter == null) throw StateError('This conversion tool is not available.');
    final extension = ConverterRegistry.extensionFor(toolId);
    final outputPath = await resolveOutputPath(sourceFiles, extension);
    final job = ConversionJob(
      id: DateTime.now().microsecondsSinceEpoch.toString(), toolId: toolId,
      sourceFiles: List.unmodifiable(sourceFiles), outputPath: outputPath,
      status: ConversionStatus.queued, progress: 0, createdAt: DateTime.now(),
      splitCuts: splitCuts == null ? null : List.unmodifiable(splitCuts),
      reduceLevel: reduceLevel,
    );
    jobs.insert(0, job);
    createTaskItem(job);
    _notify();
    await _save();
    unawaited(_pump());
    return job;
  }

  Future<void> cancel(String id) async {
    final index = jobs.indexWhere((job) => job.id == id);
    if (index < 0) return;
    final job = jobs[index];
    _tokens[id]?.cancel();
    jobs[index] = job.copyWith(status: ConversionStatus.cancelled);
    await removeTaskItem(job);
    await _save();
    _notify();
  }

  Future<ConversionJob?> retry(String id) async {
    ConversionJob? old;
    for (final job in jobs) { if (job.id == id) { old = job; break; } }
    if (old == null || old.status != ConversionStatus.failed) return null;
    jobs.remove(old);
    await removeTaskItem(old);
    return start(old.toolId, old.sourceFiles, splitCuts: old.splitCuts?.toSet(), reduceLevel: old.reduceLevel);
  }

  Future<void> _pump() async {
    while (_tokens.length < 2) {
      final index = jobs.indexWhere((job) => job.status == ConversionStatus.queued);
      if (index < 0) return;
      final job = jobs[index];
      final converter = ConverterRegistry.forTool(job.toolId);
      if (converter == null) continue;
      final token = CancelToken();
      _tokens[job.id] = token;
      jobs[index] = job.copyWith(status: ConversionStatus.running);
      updateTaskItem(jobs[index]);
      _notify();
      await _save();
      unawaited(_run(jobs[index], converter, token));
    }
  }

  Future<void> _run(ConversionJob job, Converter converter, CancelToken token) async {
    ConversionJob? completed;
    try {
      for (final source in job.sourceFiles) {
        // A missing source is reported as a failed task instead of crashing the queue.
        if (!await File(source).exists()) throw StateError('A source file was removed.');
      }
      final outputFile = await converter.convert(job, (progress) {
        final index = jobs.indexWhere((candidate) => candidate.id == job.id);
        if (index < 0 || token.isCancelled) return;
        jobs[index] = jobs[index].copyWith(progress: progress.clamp(0.0, 1.0).toDouble());
        updateTaskItem(jobs[index]);
        _notify();
        unawaited(_save());
      }, token);
      if (token.isCancelled) return;
      final warning = converter is OfflineOfficePdfConverter
          ? OfflineOfficeConversionWarnings.take(job.id)
          : null;
      final index = jobs.indexWhere((candidate) => candidate.id == job.id);
      if (index >= 0) {
        jobs[index] = jobs[index].copyWith(status: ConversionStatus.done, progress: 1, outputPath: outputFile.path, warning: warning);
        completed = jobs[index];
        completeTaskItem(jobs[index]);
      }
    } on ConversionCancelledException {
      // cancel() owns cleanup and task removal.
    } catch (error) {
      final index = jobs.indexWhere((candidate) => candidate.id == job.id);
      if (index >= 0 && !token.isCancelled) {
        if (error is ReduceAlreadyOptimizedException) {
          jobs[index] = jobs[index].copyWith(
            status: ConversionStatus.done,
            progress: 1,
            warning: 'REDUCE_ALREADY_OPTIMIZED',
          );
          completed = jobs[index];
          await removeTaskItem(job);
          return;
        }
        if (error is ZipFreeSpaceException) {
          jobs[index] = jobs[index].copyWith(status: ConversionStatus.failed, error: 'ZIP_LOW_STORAGE');
          updateTaskItem(jobs[index]);
          return;
        }
        final errorCode = error is CloudConvertApiException
            ? error.code
            : error is OfflineOfficeException
                ? error.code
            : error is SocketException
                ? 'NO_INTERNET'
                : error is TimeoutException
                    ? 'TIMEOUT'
                    : 'CONVERSION_FAILED';
        final diagnostic = error is CloudConvertApiException
            ? error.diagnostic
            : null;
        jobs[index] = jobs[index].copyWith(
          status: ConversionStatus.failed,
          error: errorCode,
          diagnostic: diagnostic ?? CloudConversionDiagnostic(
            step: 'create_job',
            code: errorCode,
            exceptionType: error.runtimeType.toString(),
            elapsedMs: 0,
            host: error is OfflineOfficeException ? 'offline' : AppConfig.converterProxyHost,
          ),
        );
        updateTaskItem(jobs[index]);
      }
    } finally {
      _tokens.remove(job.id);
      await _save();
      _notify(completed: completed);
      unawaited(_pump());
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(jobs.map((job) => job.toJson()).toList()));
    } catch (_) {}
  }

  void _notify({ConversionJob? completed}) {
    if (_disposed) return;
    notifyListeners();
    unawaited(ConversionNotifications.update(List.unmodifiable(jobs), completed: completed));
  }
  bool _disposed = false;
  @override
  void dispose() { _disposed = true; for (final token in _tokens.values) { token.cancel(); } super.dispose(); }
}
