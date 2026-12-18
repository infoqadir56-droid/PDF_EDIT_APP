import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../controllers/library_controller.dart';
import '../controllers/pdf_actions_controller.dart';
import '../models/library_item.dart';
import '../l10n/generated/app_localizations.dart';
import '../services/zip_archive_utils.dart';
import 'pdf_workspace_page.dart';

class ZipContentsScreen extends StatefulWidget {
  const ZipContentsScreen({super.key, required this.item, required this.controller});
  final LibraryItem item;
  final LibraryController controller;

  @override
  State<ZipContentsScreen> createState() => _ZipContentsScreenState();
}

class _ZipContentsScreenState extends State<ZipContentsScreen> {
  late Future<List<ZipEntryInfo>> _entries;
  Directory? _cache;
  final Map<String, Future<File?>> _imagePreviews = {};

  @override
  void initState() {
    super.initState();
    _entries = readZipCatalog(widget.item.path);
    _prepareCache();
    widget.controller.markRecent(widget.item);
  }

  Future<void> _prepareCache() async {
    final temporary = await getTemporaryDirectory();
    _cache = Directory('${temporary.path}${Platform.pathSeparator}paper_zip_extracts${Platform.pathSeparator}${widget.item.id}');
    await _cache!.create(recursive: true);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    final cache = _cache;
    if (cache != null && cache.existsSync()) {
      cache.deleteSync(recursive: true);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.item.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
    body: FutureBuilder<List<ZipEntryInfo>>(
      future: _entries,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(AppLocalizations.of(context).zipCorrupt),
          ));
        }
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final entries = snapshot.data!;
        if (widget.item.itemCount != entries.length) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            widget.controller.updateZipItemCount(widget.item, entries.length);
          });
        }
        return ListView.builder(
          itemCount: entries.length,
          itemBuilder: (context, index) {
            final entry = entries[index];
            final ext = entry.name.split('.').last.toLowerCase();
            return ListTile(
              leading: _leading(entry, ext),
              title: Text(entry.name.split('/').last.split('\\').last, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(MaterialLocalizations.of(context).formatMediumDate(entry.modified)),
              trailing: IconButton(
                tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
                icon: const Icon(Icons.more_horiz),
                onPressed: () => _entryActions(entry),
              ),
              onTap: () => _openEntry(entry),
            );
          },
        );
      },
    ),
  );

  Future<File> _extract(ZipEntryInfo entry) async {
    final cache = _cache ?? await _makeCache();
    final filename = entry.name.split('/').last.split('\\').last.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
    final destination = File('${cache.path}${Platform.pathSeparator}${DateTime.now().microsecondsSinceEpoch}_$filename');
    await extractZipEntry(widget.item.path, entry, destination.path);
    await destination.setLastModified(entry.modified);
    return destination;
  }

  Widget _leading(ZipEntryInfo entry, String extension) {
    if (!const {'jpg', 'jpeg', 'png', 'gif', 'webp'}.contains(extension)) {
      return Icon(_icon(extension), color: _color(context, extension));
    }
    final future = _imagePreviews.putIfAbsent(entry.name, () async {
      try { return await _extract(entry); } catch (_) { return null; }
    });
    return FutureBuilder<File?>(
      future: future,
      builder: (context, snapshot) => snapshot.data == null
          ? Icon(_icon(extension), color: _color(context, extension))
          : ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.file(snapshot.data!, width: 44, height: 44, fit: BoxFit.cover),
            ),
    );
  }

  Future<Directory> _makeCache() async {
    final temporary = await getTemporaryDirectory();
    final cache = await Directory('${temporary.path}${Platform.pathSeparator}paper_zip_extracts${Platform.pathSeparator}${widget.item.id}').create(recursive: true);
    _cache = cache;
    return cache;
  }

  Future<void> _openEntry(ZipEntryInfo entry) async {
    try {
      final file = await _extract(entry);
      final extension = entry.name.split('.').last.toLowerCase();
      if (extension == 'pdf') {
        final item = LibraryItem(id: 'zip-entry:${widget.item.id}:$extension', name: file.uri.pathSegments.last, path: file.path, kind: 'pdf', addedAt: entry.modified);
        if (mounted) await Navigator.push<void>(context, MaterialPageRoute(builder: (_) => PdfWorkspacePage(item: item)));
      } else {
        await widget.controller.open(LibraryItem(id: 'zip-entry:${widget.item.id}', name: file.uri.pathSegments.last, path: file.path, kind: _kind(extension), addedAt: entry.modified));
      }
    } on FormatException {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).zipCorrupt)),
      );
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).zipEntryFailure)));
    }
  }

  Future<void> _entryActions(ZipEntryInfo entry) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (context) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(title: Text(entry.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ListTile(leading: const Icon(Icons.share), title: Text(AppLocalizations.of(context).share), onTap: () => Navigator.pop(context, 'share')),
        ListTile(leading: const Icon(Icons.save_alt), title: Text(AppLocalizations.of(context).saveAs), onTap: () => Navigator.pop(context, 'save')),
      ])),
    );
    if (action == null || !mounted) return;
    try {
      final file = await _extract(entry);
      final name = entry.name.split('/').last.split('\\').last;
      if (action == 'share') {
        await PdfActionsController.shareAnyLibraryFile(file.path, name);
      } else {
        await PdfActionsController.saveLibraryFileCopy(file.path, name);
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).zipEntryFailure)));
    }
  }

  String _kind(String ext) => switch (ext) {
    'pdf' => 'pdf', 'doc' || 'docx' => 'word', 'xls' || 'xlsx' => 'excel',
    'ppt' || 'pptx' => 'powerpoint', 'rtf' => 'rtf',
    'jpg' || 'jpeg' || 'png' || 'gif' || 'webp' => 'image', _ => 'other',
  };

  IconData _icon(String ext) => switch (ext) {
    'pdf' => Icons.picture_as_pdf_rounded,
    'doc' || 'docx' => Icons.article_rounded,
    'xls' || 'xlsx' => Icons.table_chart_rounded,
    'ppt' || 'pptx' => Icons.slideshow_rounded,
    'rtf' => Icons.description_outlined,
    'jpg' || 'jpeg' || 'png' || 'gif' || 'webp' => Icons.image_rounded,
    _ => Icons.insert_drive_file_rounded,
  };

  Color _color(BuildContext context, String ext) => switch (ext) {
    'doc' || 'docx' => const Color(0xff398ed8),
    'xls' || 'xlsx' => const Color(0xff45a878),
    'ppt' || 'pptx' => const Color(0xffe8754d),
    'rtf' => const Color(0xff9270c9),
    'pdf' => const Color(0xffdf5555),
    _ => Theme.of(context).colorScheme.onSurfaceVariant,
  };
}
