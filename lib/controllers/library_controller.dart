import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/library_item.dart';
import '../models/conversion_job.dart';
import '../services/conversion_manager.dart';
import '../services/split_plan.dart';
import '../services/reduce_result.dart';
import '../services/zip_archive_utils.dart';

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
    var normalizedZipMetadata = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        items = decoded.map((e) => LibraryItem.fromJson(e as Map<String, dynamic>))
            .where((e) => e.path.startsWith('demo:') ||
                e.kind == 'conversion' ||
                (e.kind == 'folder' ? Directory(e.path).existsSync() : File(e.path).existsSync())).toList();
        for (var index = 0; index < items.length; index++) {
          final item = items[index];
          if (item.kind != 'conversion' && item.path.toLowerCase().endsWith('.zip')) {
            final name = item.name.toLowerCase().endsWith('.zip')
                ? item.name.substring(0, item.name.length - 4) : item.name;
            items[index] = item.copyWith(
              name: name,
              kind: 'zip',
              itemCount: item.itemCount ?? await _safeZipItemCount(item.path),
            );
            normalizedZipMetadata = true;
          }
        }
      }
    } catch (_) { error = 'Could not load your saved library.'; }
    if (normalizedZipMetadata) await _save();
    await conversions.restore();
    await _cleanZipTempCache();
    loading = false;
    notifyListeners();
  }

  Future<void> addFiles({bool imagesOnly = false, String? targetDirectory}) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true, type: imagesOnly ? FileType.image : FileType.custom,
        allowedExtensions: imagesOnly ? null : ['pdf', 'png', 'jpg', 'jpeg', 'webp', 'gif', 'zip']);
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
        final isZip = safeName.toLowerCase().endsWith('.zip');
        items.insert(0, LibraryItem(id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: isZip ? safeName.substring(0, safeName.length - 4) : safeName, path: copied.path,
          kind: _isImage(safeName) ? 'image' : safeName.toLowerCase().endsWith('.zip') ? 'zip' : 'pdf',
          addedAt: DateTime.now(), itemCount: isZip
              ? await _safeZipItemCount(copied.path) : null));
      }
      await _save();
    } catch (_) { error = 'Could not add the selected files.'; notifyListeners(); }
  }

  Future<void> updateZipItemCount(LibraryItem item, int count) async {
    items = items.map((entry) => entry.id == item.id
      ? entry.copyWith(kind: 'zip', itemCount: count) : entry).toList();
    await _save();
  }

  Future<void> renameZipItem(LibraryItem item, String baseName) async {
    final safe = baseName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_').trim();
    if (safe.isEmpty) throw ArgumentError('Enter a name.');
    final destination = '${File(item.path).parent.path}${Platform.pathSeparator}$safe.zip';
    if (destination != item.path && await File(destination).exists()) {
      throw StateError('A file with that name already exists.');
    }
    if (destination != item.path) await File(item.path).rename(destination);
    items = items.map((entry) => entry.id == item.id
        ? entry.copyWith(name: safe, path: destination) : entry).toList();
    await _save();
  }

  Future<void> moveZipItem(LibraryItem item, String directory) async {
    final destination = '$directory${Platform.pathSeparator}${item.name}.zip';
    if (destination == item.path) return;
    if (await File(destination).exists()) {
      throw StateError('A file with that name already exists in this folder.');
    }
    await File(item.path).rename(destination);
    items = items.map((entry) => entry.id == item.id
        ? entry.copyWith(path: destination) : entry).toList();
    await _save();
  }

  Future<int?> _safeZipItemCount(String path) async {
    try { return (await readZipCatalog(path)).length; } catch (_) { return null; }
  }

  Future<void> _cleanZipTempCache() async {
    // This cache is used by Android ZIP extraction. Desktop widget tests may
    // not provide the path-provider platform channel, so do not block startup.
    if (!Platform.isAndroid) return;
    try {
      final temporary = await getTemporaryDirectory();
      await cleanZipTempCache(temporary.path);
    } catch (_) {}
  }

  Future<LibraryItem> addGeneratedFile(String sourcePath, String name, {String kind = 'pdf', String? targetDirectory}) async {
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
      final item = LibraryItem(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: safeName,
        path: copied.path,
        kind: kind,
        addedAt: DateTime.now(),
      );
      items.insert(0, item);
      await _save();
      return item;
    } catch (_) {
      error = 'Could not add the generated file to your library.';
      notifyListeners();
      rethrow;
    }
  }

  Future<LibraryItem> addGeneratedBytes(Uint8List bytes, String name, {String kind = 'pdf'}) async {
    final dir = await getApplicationDocumentsDirectory();
    final libraryDir = Directory('${dir.path}${Platform.pathSeparator}paper_library');
    await libraryDir.create(recursive: true);
    final safeName = name.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
    final dot = safeName.lastIndexOf('.');
    final stem = dot > 0 ? safeName.substring(0, dot) : safeName;
    final ext = dot > 0 ? safeName.substring(dot) : '';
    var destination = '${libraryDir.path}${Platform.pathSeparator}$safeName';
    var suffix = 1;
    while (File(destination).existsSync()) {
      destination = '${libraryDir.path}${Platform.pathSeparator}$stem-($suffix)$ext';
      suffix++;
    }
    final file = File(destination);
    await file.writeAsBytes(bytes, flush: true);
    final item = LibraryItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: file.uri.pathSegments.last,
      path: file.path,
      kind: kind,
      addedAt: DateTime.now(),
    );
    items.insert(0, item);
    await _save();
    return item;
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
    if (extension == 'split') {
      var suffix = 0;
      var folder = '${target}${Platform.pathSeparator}${SplitPlan.outputFolderName(source.path)}';
      while (Directory(folder).existsSync() || File(folder).existsSync() || items.any((item) => item.path == folder)) {
        suffix++;
        folder = '${target}${Platform.pathSeparator}${SplitPlan.outputFolderName(source.path, suffix: suffix)}';
      }
      return folder;
    }
      if (extension == 'reduced') {
        var output = '$target${Platform.pathSeparator}${reducedFileName(source.path)}';
        var suffix = 1;
        while (File(output).existsSync() || items.any((item) => item.path == output)) {
          output = '$target${Platform.pathSeparator}${reducedFileName(source.path, suffix: suffix)}';
          suffix++;
        }
        return output;
      }
      if (extension == 'zip') {
        var output = '${target}${Platform.pathSeparator}${zipOutputName(sources.first)}';
        var suffix = 1;
        while (File(output).existsSync() || items.any((item) => item.path == output)) {
          output = '${target}${Platform.pathSeparator}${zipOutputName(sources.first, suffix: suffix)}';
          suffix++;
        }
        return output;
      }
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
      name: job.toolId == 'zip' ? job.outputName.substring(0, job.outputName.length - 4) : job.outputName,
      path: job.outputPath, kind: 'conversion',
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
    if (job.toolId == 'split') {
      final outputDirectory = File(job.outputPath).parent;
      items.removeWhere((item) => item.jobId == job.id);
      items.insert(0, LibraryItem(
        id: 'split:${job.id}',
        name: outputDirectory.uri.pathSegments.where((part) => part.isNotEmpty).last,
        path: outputDirectory.path,
        kind: 'folder',
        addedAt: job.createdAt,
      ));
      final pdfFiles = outputDirectory.listSync().whereType<File>()
          .where((file) => file.path.toLowerCase().endsWith('.pdf')).toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      for (final file in pdfFiles) {
        items.insert(0, LibraryItem(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: file.uri.pathSegments.last,
          path: file.path,
          kind: 'pdf',
          addedAt: job.createdAt,
        ));
      }
      notifyListeners();
      _save();
      return;
    }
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
    if (job.toolId == 'zip') {
      final name = job.outputName.substring(0, job.outputName.length - 4);
      items = items.map((item) => item.jobId == job.id
        ? item.copyWith(name: name, kind: 'zip', itemCount: job.sourceFiles.length,
            jobStatus: job.status.name, progress: 1) : item).toList();
      notifyListeners();
      _save();
      return;
    }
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
    try {
      if (job.toolId == 'split') {
        final directory = Directory(job.outputPath);
        if (await directory.exists()) await directory.delete(recursive: true);
      } else {
        final file = File(job.outputPath);
        if (await file.exists()) await file.delete();
      }
    } catch (_) {}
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
