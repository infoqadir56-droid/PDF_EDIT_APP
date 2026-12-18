import 'dart:io';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart' as pdfx;
import '../controllers/library_controller.dart';
import '../controllers/pdf_actions_controller.dart';
import '../models/library_item.dart';
import '../models/conversion_job.dart';
import '../services/conversion_strings.dart';
import '../l10n/generated/app_localizations.dart';
import 'pdf_workspace_page.dart';
import 'saved_file_actions_sheet.dart';

class FolderContentsScreen extends StatefulWidget {
  const FolderContentsScreen({super.key, required this.folder, required this.controller, this.showSplitComplete = false});
  final LibraryItem folder;
  final LibraryController controller;
  final bool showSplitComplete;

  @override
  State<FolderContentsScreen> createState() => _FolderContentsScreenState();
}

class _FolderContentsScreenState extends State<FolderContentsScreen> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
    if (widget.showSplitComplete) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).splitComplete)),
        );
      });
    }
  }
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
        : widget.showSplitComplete
        ? _splitResultGrid(items)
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

  Widget _splitResultGrid(List<LibraryItem> items) => GridView.builder(
    padding: const EdgeInsets.all(16),
    itemCount: items.length,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2, crossAxisSpacing: 14, mainAxisSpacing: 16,
      childAspectRatio: .68,
    ),
    itemBuilder: (context, index) {
      final item = items[index];
      return _SplitResultTile(
        item: item,
        onOpen: () async {
          await widget.controller.markRecent(item);
          if (!context.mounted) return;
          await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PdfWorkspacePage(item: item)));
        },
        onMore: () => _showSplitResultActions(item),
      );
    },
  );

  Future<void> _showSplitResultActions(LibraryItem item) async {
    final action = await showSavedFileActionsSheet(context, item);
    if (!mounted) return;
    final strings = ConversionStrings(Localizations.localeOf(context));
    try {
      if (action == 'share') {
        await PdfActionsController.shareAnyLibraryFile(item.path, item.name);
      } else if (action == 'save_copy') {
        final saved = await PdfActionsController.saveLibraryFileCopy(item.path, item.name);
        if (saved && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(strings.text('saved'))));
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(strings.text('fileActionFailed'))));
    }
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

class _SplitResultTile extends StatefulWidget {
  const _SplitResultTile({required this.item, required this.onOpen, required this.onMore});
  final LibraryItem item;
  final VoidCallback onOpen;
  final VoidCallback onMore;
  @override
  State<_SplitResultTile> createState() => _SplitResultTileState();
}

class _SplitResultTileState extends State<_SplitResultTile> {
  late final Future<Uint8List?> _preview = _render();

  Future<Uint8List?> _render() async {
    try {
      final document = await pdfx.PdfDocument.openFile(widget.item.path);
      final page = await document.getPage(1);
      try {
        final image = await page.render(width: page.width * .65, height: page.height * .65, format: pdfx.PdfPageImageFormat.jpeg);
        return image?.bytes;
      } finally {
        await page.close();
        await document.close();
      }
    } catch (_) { return null; }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final material = MaterialLocalizations.of(context);
    final timestamp = widget.item.addedAt;
    final date = '${material.formatMediumDate(timestamp)} ${material.formatTimeOfDay(TimeOfDay.fromDateTime(timestamp))}';
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: widget.onOpen,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(children: [
            Expanded(child: FutureBuilder<Uint8List?>(
              future: _preview,
              builder: (context, snapshot) => snapshot.data == null
                  ? Center(child: Icon(Icons.picture_as_pdf_outlined, size: 40, color: theme.colorScheme.onSurfaceVariant))
                  : Image.memory(snapshot.data!, fit: BoxFit.contain, gaplessPlayback: true),
            )),
            Text(widget.item.name, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Text(date, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 6),
            IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
              onPressed: widget.onMore,
              icon: const Icon(Icons.more_horiz),
            ),
          ]),
        ),
      ),
    );
  }
}
