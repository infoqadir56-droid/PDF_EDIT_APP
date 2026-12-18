import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../controllers/library_controller.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/library_item.dart';
import '../services/extract_pdf_service.dart';
import '../services/pdf_thumbnail_cache.dart';
import 'pdf_workspace_page.dart';

class PdfExtractScreen extends StatefulWidget {
  const PdfExtractScreen({
    super.key,
    required this.filePath,
    required this.controller,
  });

  final String filePath;
  final LibraryController controller;

  @override
  State<PdfExtractScreen> createState() => _PdfExtractScreenState();
}

class _PdfExtractScreenState extends State<PdfExtractScreen> {
  late final PdfThumbnailCache _thumbnails = PdfThumbnailCache(widget.filePath);
  final Set<int> _selected = {};
  int? _pageCount;
  Object? _loadError;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _loadPages();
  }

  Future<void> _loadPages() async {
    try {
      final count = await _thumbnails.pageCount;
      if (count < 1) throw const FormatException('PDF has no pages.');
      if (mounted) setState(() => _pageCount = count);
    } catch (error) {
      if (mounted) setState(() => _loadError = error);
    }
  }

  @override
  void dispose() {
    _thumbnails.dispose();
    super.dispose();
  }

  bool get _allSelected =>
      _pageCount != null && _pageCount! > 0 && _selected.length == _pageCount;

  void _toggleAll(bool? checked) {
    setState(() {
      if (checked == true) {
        _selected
          ..clear()
          ..addAll(List<int>.generate(_pageCount ?? 0, (index) => index));
      } else {
        _selected.clear();
      }
    });
  }

  void _togglePage(int index) {
    setState(() {
      if (!_selected.add(index)) _selected.remove(index);
    });
  }

  Future<void> _extract() async {
    if (_exporting || _selected.isEmpty) return;
    setState(() => _exporting = true);
    final progress = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    var progressOpen = true;
    String? tempPath;
    try {
      final temp = await getTemporaryDirectory();
      tempPath =
          '${temp.path}${Platform.pathSeparator}extract_${DateTime.now().microsecondsSinceEpoch}.pdf';
      await ExtractPdfService.extract(
        sourcePath: widget.filePath,
        outputPath: tempPath,
        pageIndexes: _selected.toList(),
      );
      final sourceName = File(widget.filePath).uri.pathSegments.last;
      final extension = sourceName.lastIndexOf('.');
      final stem = extension > 0
          ? sourceName.substring(0, extension)
          : sourceName;
      final outputName = '${stem}_extracted.pdf';
      final previousIds = widget.controller.items
          .map((item) => item.id)
          .toSet();
      await widget.controller.addGeneratedFile(tempPath, outputName);
      LibraryItem? outputItem;
      for (final item in widget.controller.items) {
        if (!previousIds.contains(item.id) && item.kind == 'pdf') {
          outputItem = item;
          break;
        }
      }
      if (outputItem == null) {
        throw StateError('The extracted PDF was not added to the library.');
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      progressOpen = false;
      await progress;
      Navigator.of(context).pop();
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => PdfWorkspacePage(item: outputItem!),
        ),
      );
    } catch (_) {
      if (mounted) {
        if (progressOpen) Navigator.of(context).pop();
        await progress;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).extractFailure)),
        );
      }
    } finally {
      if (tempPath != null) {
        try {
          await File(tempPath).delete();
        } catch (_) {}
      }
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final count = _pageCount;
    return Scaffold(
      appBar: AppBar(title: Text(l.toolExtractPages), centerTitle: true),
      body: _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l.extractFailure,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            )
          : count == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Material(
                  color: theme.colorScheme.primaryContainer,
                  child: SizedBox(
                    height: 48,
                    child: Row(
                      children: [
                        Checkbox(
                          tristate: true,
                          value: _selected.isEmpty
                              ? false
                              : _allSelected
                              ? true
                              : null,
                          onChanged: _toggleAll,
                        ),
                        InkWell(
                          onTap: () => _toggleAll(!_allSelected),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Text(l.extractAll),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          l.extractSelectedCount(_selected.length),
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(width: 16),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth < 500
                          ? 2
                          : (constraints.maxWidth / 190).floor().clamp(2, 5);
                      return GridView.builder(
                        padding: const EdgeInsets.all(14),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 14,
                          childAspectRatio: .67,
                        ),
                        itemCount: count,
                        itemBuilder: (context, index) =>
                            _pageTile(context, index, theme),
                      );
                    },
                  ),
                ),
              ],
            ),
      bottomNavigationBar: count == null || _loadError != null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: _selected.isEmpty || _exporting
                        ? null
                        : _extract,
                    icon: const Icon(Icons.file_download_outlined),
                    label: Text(l.extractAction),
                    style: FilledButton.styleFrom(shape: const StadiumBorder()),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _pageTile(BuildContext context, int index, ThemeData theme) {
    final selected = _selected.contains(index);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () => _togglePage(index),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(9),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: FutureBuilder<Uint8List?>(
                          future: _thumbnails.render(index + 1),
                          builder: (context, snapshot) => snapshot.data == null
                              ? Center(
                                  child: Icon(
                                    Icons.picture_as_pdf_outlined,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                )
                              : Image.memory(
                                  snapshot.data!,
                                  fit: BoxFit.contain,
                                  gaplessPlayback: true,
                                ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        left: 4,
                        child: Checkbox(
                          value: selected,
                          onChanged: (_) => _togglePage(index),
                          fillColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? theme.colorScheme.primary
                                : theme.colorScheme.surface.withValues(
                                    alpha: .9,
                                  ),
                          ),
                          side: BorderSide(color: theme.colorScheme.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                height: 38,
                child: Center(
                  child: Text('${index + 1}', style: theme.textTheme.bodyLarge),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
