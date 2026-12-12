import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../controllers/library_controller.dart';
import '../controllers/pdf_actions_controller.dart';
import '../models/library_item.dart';
import '../models/conversion_job.dart';
import '../services/conversion_strings.dart';
import 'pdf_workspace_page.dart';
import 'saved_file_actions_sheet.dart';

class FolderContentsScreen extends StatefulWidget {
  const FolderContentsScreen({super.key, required this.folder, required this.controller});
  final LibraryItem folder;
  final LibraryController controller;

  @override
  State<FolderContentsScreen> createState() => _FolderContentsScreenState();
}

class _FolderContentsScreenState extends State<FolderContentsScreen> {
  @override
  void initState() { super.initState(); widget.controller.addListener(_refresh); }
  @override
  void dispose() { widget.controller.removeListener(_refresh); super.dispose(); }
  void _refresh() { if (mounted) setState(() {}); }

  @override
  Widget build(BuildContext context) {
    final items = widget.controller.items.where((item) =>
      item.kind != 'folder' && File(item.path).parent.path == widget.folder.path).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.folder.name), actions: [
        IconButton(tooltip: 'Add files', icon: const Icon(Icons.add), onPressed: () => widget.controller.addFiles(targetDirectory: widget.folder.path)),
      ]),
      body: items.isEmpty
        ? const Center(child: Text('This folder is empty. Tap + to add files.'))
        : ListView.builder(itemCount: items.length, itemBuilder: (context, index) {
            final item = items[index];
            return ListTile(
              leading: Icon(_icon(item.kind), color: _color(item.kind)),
              title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: item.kind == 'conversion' ? _taskControl(item) : null,
              onTap: () async {
                if (item.kind == 'conversion') return;
                if (item.kind != 'pdf') {
                  final opened = await widget.controller.open(item);
                  if (opened || !context.mounted) return;
                  final action = await showSavedFileActionsSheet(context, item);
                  if (!context.mounted) return;
                  final strings = ConversionStrings(Localizations.localeOf(context));
                  try {
                    if (action == 'share') {
                      await PdfActionsController.shareAnyLibraryFile(item.path, item.name);
                    } else if (action == 'save_copy') {
                      final saved = await PdfActionsController.saveLibraryFileCopy(item.path, item.name);
                      if (saved && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(strings.text('saved'))),
                        );
                      }
                    }
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(strings.text('fileActionFailed'))),
                      );
                    }
                  }
                  return;
                }
                await widget.controller.markRecent(item);
                if (!context.mounted) return;
                await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PdfWorkspacePage(item: item)));
              },
            );
          }),
    );
  }

  IconData _icon(String kind) => switch (kind) {
    'word' => Icons.article_rounded, 'excel' => Icons.table_chart_rounded,
    'powerpoint' => Icons.slideshow_rounded, 'image' => Icons.image_outlined,
    'text' || 'rtf' => Icons.description_outlined, _ => Icons.picture_as_pdf_outlined,
  };

  Color _color(String kind) => switch (kind) {
    'word' => const Color(0xff398ed8), 'excel' => const Color(0xff45a878),
    'powerpoint' => const Color(0xffe8754d), 'image' => const Color(0xffffb74d),
    _ => Theme.of(context).colorScheme.primary,
  };

  Widget _taskControl(LibraryItem item) {
    final strings = ConversionStrings(Localizations.localeOf(context));
    if (item.jobStatus == ConversionStatus.failed.name) {
      return IconButton(tooltip: strings.text('failed'), color: Colors.redAccent, icon: const Icon(Icons.warning_amber_rounded), onPressed: () => _failedTask(item));
    }
    return SizedBox(width: 30, height: 30, child: Stack(alignment: Alignment.center, children: [
      CircularProgressIndicator(value: item.progress <= 0 ? null : item.progress, strokeWidth: 3, color: Theme.of(context).colorScheme.primary, backgroundColor: const Color(0xffe8dff7)),
      IconButton(padding: EdgeInsets.zero, constraints: const BoxConstraints.tightFor(width: 28, height: 28), tooltip: strings.text('delete'), icon: const Icon(Icons.close_rounded, size: 17), onPressed: () => _deleteTask(item)),
    ]));
  }

  Future<void> _deleteTask(LibraryItem item) async {
    final strings = ConversionStrings(Localizations.localeOf(context));
    final accepted = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(strings.text('delete')), content: Text(strings.text('deleteQuestion')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(strings.text('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), style: FilledButton.styleFrom(backgroundColor: const Color(0xfff45d5d)), child: Text(strings.text('okay')))],
    ));
    if (accepted == true && item.jobId != null) await widget.controller.conversions.cancel(item.jobId!);
  }

  Future<void> _failedTask(LibraryItem item) async {
    final strings = ConversionStrings(Localizations.localeOf(context));
    final action = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: Text(strings.text('failed')), content: Text(item.name),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, 'delete'), child: Text(strings.text('delete'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, 'retry'), child: Text(strings.text('retry')))],
    ));
    if (item.jobId == null) return;
    if (action == 'delete') await widget.controller.conversions.cancel(item.jobId!);
    if (action == 'retry') await widget.controller.conversions.retry(item.jobId!);
  }
}
