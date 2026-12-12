import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/library_item.dart';
import '../models/conversion_job.dart';
import '../services/conversion_manager.dart';

class LibraryController extends ChangeNotifier {
  static const _storageKey = 'paper.library.v1';
  List<LibraryItem> items = [];
  late final ConversionManager conversions = ConversionManager(
    createTaskItem: _createConversionItem,
    updateTaskItem: _updateConversionItem,
    completeTaskItem: _completeConversionItem,
    removeTaskItem: _removeConversionItem,
    resolveOutputPath: _resolveConversionPath,
  );
  bool loading = true;
  String? error;

  @override
  void dispose() {
    conversions.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        items = decoded.map((e) => LibraryItem.fromJson(e as Map<String, dynamic>))
            .where((e) => e.path.startsWith('demo:') ||
                e.kind == 'conversion' ||
                (e.kind == 'folder' ? Directory(e.path).existsSync() : File(e.path).existsSync())).toList();
      }
    } catch (_) { error = 'Could not load your saved library.'; }
    await conversions.restore();
    loading = false;
    notifyListeners();
  }

  Future<void> addFiles({bool imagesOnly = false, String? targetDirectory}) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true, type: imagesOnly ? FileType.image : FileType.custom,
        allowedExtensions: imagesOnly ? null : ['pdf', 'png', 'jpg', 'jpeg', 'webp', 'gif']);
      if (result == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final libraryDir = Directory(targetDirectory ?? '${dir.path}${Platform.pathSeparator}paper_library');
      await libraryDir.create(recursive: true);
      for (final file in result.files) {
        if (file.path == null) continue;
        final source = File(file.path!);
        final safeName = file.name.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
        var destination = '${libraryDir.path}${Platform.pathSeparator}$safeName';
        if (File(destination).existsSync()) {
          final dot = safeName.lastIndexOf('.');
          final stem = dot > 0 ? safeName.substring(0, dot) : safeName;
          final ext = dot > 0 ? safeName.substring(dot) : '';
          destination = '${libraryDir.path}${Platform.pathSeparator}$stem-${DateTime.now().microsecondsSinceEpoch}$ext';
        }
        final copied = await source.copy(destination);
        items.insert(0, LibraryItem(id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: safeName, path: copied.path,
          kind: _isImage(safeName) ? 'image' : 'pdf', addedAt: DateTime.now()));
      }
      await _save();
    } catch (_) { error = 'Could not add the selected files.'; notifyListeners(); }
  }

  Future<void> addGeneratedFile(String sourcePath, String name, {String kind = 'pdf', String? targetDirectory}) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final libraryDir = Directory(targetDirectory ?? '${dir.path}${Platform.pathSeparator}paper_library');
      await libraryDir.create(recursive: true);
      final safeName = name.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
      var destination = '${libraryDir.path}${Platform.pathSeparator}$safeName';
      var suffix = 1;
      while (File(destination).existsSync()) {
        final dot = safeName.lastIndexOf('.');
        final stem = dot > 0 ? safeName.substring(0, dot) : safeName;
        final ext = dot > 0 ? safeName.substring(dot) : '';
        destination = '${libraryDir.path}${Platform.pathSeparator}$stem-($suffix)$ext';
        suffix++;
      }
      final copied = await File(sourcePath).copy(destination);
      items.insert(0, LibraryItem(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: safeName,
        path: copied.path,
        kind: kind,
        addedAt: DateTime.now(),
      ));
      await _save();
    } catch (_) {
      error = 'Could not add the generated file to your library.';
      notifyListeners();
      rethrow;
    }
  }

  Future<String> _resolveConversionPath(List<String> sources, String extension) async {
    final docs = await getApplicationDocumentsDirectory();
    final root = Directory('${docs.path}${Platform.pathSeparator}paper_library');
    await root.create(recursive: true);
    final source = File(sources.first);
    final rootPath = root.absolute.path;
    final sourceParent = source.parent.absolute.path;
    final target = sourceParent == rootPath || sourceParent.startsWith('$rootPath${Platform.pathSeparator}')
        ? sourceParent : rootPath;
    final basename = source.uri.pathSegments.isEmpty ? 'converted' : source.uri.pathSegments.last;
    final dot = basename.lastIndexOf('.');
    final stem = dot > 0 ? basename.substring(0, dot) : basename;
    final safeStem = stem.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
    var output = '$target${Platform.pathSeparator}${safeStem}_convert.$extension';
    var suffix = 1;
    while (File(output).existsSync() || items.any((item) => item.path == output)) {
      output = '$target${Platform.pathSeparator}${safeStem}_convert-($suffix).$extension';
      suffix++;
    }
    return output;
  }

  void _createConversionItem(ConversionJob job) {
    items.insert(0, LibraryItem(id: 'conversion:${job.id}', jobId: job.id,
      name: job.outputName, path: job.outputPath, kind: 'conversion',
      jobStatus: job.status.name, error: job.error, diagnostic: job.diagnostic,
      progress: job.progress, addedAt: job.createdAt));
    notifyListeners();
    _save();
  }

  void _updateConversionItem(ConversionJob job) {
    items = items.map((item) => item.jobId == job.id
      ? item.copyWith(jobStatus: job.status.name, error: job.error,
          clearError: job.error == null, diagnostic: job.diagnostic,
          progress: job.progress) : item).toList();
    notifyListeners();
    _save();
  }

  void _completeConversionItem(ConversionJob job) {
    if (job.toolId == 'pdfJpg' || job.toolId == 'pdfPng') {
      final outputDirectory = File(job.outputPath).parent;
      if (outputDirectory.path != File(job.sourceFiles.first).parent.path) {
        items.removeWhere((item) => item.jobId == job.id);
        items.insert(0, LibraryItem(
          id: 'images:${job.id}', name: outputDirectory.uri.pathSegments.where((part) => part.isNotEmpty).last,
          path: outputDirectory.path, kind: 'folder', addedAt: job.createdAt,
        ));
        for (final entity in outputDirectory.listSync().whereType<File>().where((file) => file.path.toLowerCase().endsWith('.jpg') || file.path.toLowerCase().endsWith('.png'))) {
          items.insert(0, LibraryItem(id: DateTime.now().microsecondsSinceEpoch.toString(), name: entity.uri.pathSegments.last,
            path: entity.path, kind: 'image', addedAt: job.createdAt));
        }
        notifyListeners();
        _save();
        return;
      }
    }
    final extension = job.outputName.split('.').last.toLowerCase();
    final kind = switch (extension) {
      'docx' || 'doc' => 'word', 'xlsx' || 'xls' => 'excel',
      'pptx' || 'ppt' => 'powerpoint', 'txt' => 'text', 'rtf' => 'rtf',
      'jpg' || 'jpeg' || 'png' => 'image', _ => 'pdf',
    };
    items = items.map((item) => item.jobId == job.id
      ? item.copyWith(kind: kind, jobStatus: job.status.name, progress: 1) : item).toList();
    notifyListeners();
    _save();
  }

  Future<void> _removeConversionItem(ConversionJob job) async {
    items.removeWhere((item) => item.jobId == job.id);
    try { final file = File(job.outputPath); if (await file.exists()) await file.delete(); } catch (_) {}
    notifyListeners();
    await _save();
  }

  Future<void> createFolder(String name) async {
    final docs = await getApplicationDocumentsDirectory();
    final root = Directory('${docs.path}${Platform.pathSeparator}paper_library');
    await root.create(recursive: true);
    final safeName = name.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
    final folder = Directory('${root.path}${Platform.pathSeparator}$safeName');
    if (await folder.exists()) throw StateError('A folder with that name already exists.');
    await folder.create();
    items.insert(0, LibraryItem(id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: safeName, path: folder.path, kind: 'folder', addedAt: DateTime.now()));
    await _save();
  }

  Future<void> toggleFavorite(LibraryItem item) async {
    items = items.map((e) => e.id == item.id ? e.copyWith(isFavorite: !e.isFavorite) : e).toList();
    await _save();
  }

  Future<void> remove(LibraryItem item) async {
    items.removeWhere((e) => e.id == item.id);
    try {
      if (!item.path.startsWith('demo:')) {
        if (item.kind == 'folder') {
          await Directory(item.path).delete(recursive: true);
        } else {
          await File(item.path).delete();
        }
      }
    } catch (_) {}
    await _save();
  }

  Future<bool> open(LibraryItem item) async {
    if (item.path.startsWith('demo:')) return true;
    await markRecent(item);
    try {
      final result = await OpenFilex.open(item.path);
      return result.type == ResultType.done;
    } catch (_) {
      return false;
    }
  }

  Future<void> markRecent(LibraryItem item) async {
    if (item.path.startsWith('demo:')) return;
    items = items.map((e) => e.id == item.id
        ? e.copyWith(addedAt: DateTime.now(), isRecent: true)
        : e).toList();
    await _save();
  }

  Future<void> removeFromRecents(LibraryItem item) async {
    items = items.map((e) => e.id == item.id ? e.copyWith(isRecent: false) : e).toList();
    await _save();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(items.map((e) => e.toJson()).toList()));
      error = null;
    } catch (_) { error = 'Could not save your library.'; }
    notifyListeners();
  }
  bool _isImage(String name) => ['.png', '.jpg', '.jpeg', '.webp', '.gif']
      .any(name.toLowerCase().endsWith);
}
