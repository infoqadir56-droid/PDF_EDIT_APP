import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart' as pdfx;
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

import '../controllers/library_controller.dart';
import '../l10n/generated/app_localizations.dart';
import 'tool_file_picker_page.dart';
import 'tools_page.dart';
import 'pdf_workspace_page.dart';

class _MergeSource {
  const _MergeSource(this.id, this.path, this.name, this.pageCount);
  final String id;
  final String path;
  final String name;
  final int pageCount;
}

class _MergePage {
  const _MergePage(this.sourceId, this.pageIndex);
  final String sourceId;
  final int pageIndex;
}

class PdfMergeScreen extends StatefulWidget {
  const PdfMergeScreen({super.key, required this.controller});
  final LibraryController controller;

  @override
  State<PdfMergeScreen> createState() => _PdfMergeScreenState();
}

class _PdfMergeScreenState extends State<PdfMergeScreen> {
  final List<_MergeSource> _sources = [];
  final List<_MergePage> _pages = [];
  bool _showPages = false;
  bool _working = false;
  bool _addingPdf = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _addPdf(insertAt: 0);
    });
  }

  Future<void> _addPdf({int? insertAt}) async {
    if (_addingPdf || _working) return;
    setState(() => _addingPdf = true);
    try {
      final item = ToolItem('merge', (l) => l.toolMerge, ToolIconKind.merge);
      final path = await Navigator.push<List<String>>(
        context,
        MaterialPageRoute(
          builder: (_) => ToolFilePickerPage(
            item: item,
            config: const ToolPickerConfig(extensions: ['pdf']),
            controller: widget.controller,
          ),
        ),
      );
      if (!mounted || path == null || path.isEmpty) return;
      final file = File(path.first);
      if (!await file.exists()) return;
      try {
        final document = await pdfx.PdfDocument.openFile(file.path);
        final count = document.pagesCount;
        await document.close();
        if (count < 1) return;
        final source = _MergeSource(
          DateTime.now().microsecondsSinceEpoch.toString(),
          file.path,
          file.uri.pathSegments.last,
          count,
        );
        final sourceIndex = (insertAt ?? _sources.length)
            .clamp(0, _sources.length)
            .toInt();
        setState(() {
          _sources.insert(sourceIndex, source);
          var pageIndex = _pages.length;
          for (final followingSource in _sources.skip(sourceIndex + 1)) {
            final followingPage = _pages.indexWhere(
              (page) => page.sourceId == followingSource.id,
            );
            if (followingPage >= 0) {
              pageIndex = followingPage;
              break;
            }
          }
          _pages.insertAll(
            pageIndex,
            List.generate(count, (i) => _MergePage(source.id, i)),
          );
        });
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context).mergeOpenFailed),
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _addingPdf = false);
    }
  }

  void _deleteSource(_MergeSource source) {
    setState(() {
      _sources.removeWhere((item) => item.id == source.id);
      _pages.removeWhere((page) => page.sourceId == source.id);
    });
  }

  void _deletePage(_MergePage page) => setState(() => _pages.remove(page));

  void _movePage(int oldIndex, int newIndex) {
    if (oldIndex == newIndex ||
        oldIndex < 0 ||
        newIndex < 0 ||
        oldIndex >= _pages.length ||
        newIndex >= _pages.length)
      return;
    setState(() {
      final page = _pages.removeAt(oldIndex);
      _pages.insert(newIndex, page);
    });
  }

  Future<void> _merge() async {
    if (_pages.isEmpty || _working) return;
    setState(() => _working = true);
    try {
      final output = sf.PdfDocument();
      // Page templates already contain the source page's margins.
      output.pageSettings.margins.all = 0;
      final opened = <String, sf.PdfDocument>{};
      try {
        final outputPages = _showPages
            ? List<_MergePage>.of(_pages)
            : [
                for (final source in _sources)
                  ..._pages.where((page) => page.sourceId == source.id),
              ];
        for (final entry in outputPages) {
          var source = opened[entry.sourceId];
          if (source == null) {
            final metadata = _sources.firstWhere((s) => s.id == entry.sourceId);
            source = sf.PdfDocument(
              inputBytes: await File(metadata.path).readAsBytes(),
            );
            opened[entry.sourceId] = source;
          }
          final sourcePage = source.pages[entry.pageIndex];
          final pageSize = sourcePage.size;
          output.pageSettings.size = pageSize;
          final target = output.pages.add();
          target.graphics.drawPdfTemplate(
            sourcePage.createTemplate(),
            Offset.zero,
            pageSize,
          );
        }
        final bytes = Uint8List.fromList(await output.save());
        final name = 'Merged_${DateTime.now().millisecondsSinceEpoch}.pdf';
        final mergedItem = await widget.controller.addGeneratedBytes(
          bytes,
          name,
        );
        if (mounted) {
          final navigator = Navigator.of(context, rootNavigator: true);
          navigator.pop();
          await navigator.push<void>(
            MaterialPageRoute<void>(
              builder: (_) => PdfWorkspacePage(item: mergedItem),
            ),
          );
        }
      } finally {
        output.dispose();
        for (final document in opened.values) {
          document.dispose();
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).mergeFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  void dispose() {
    _MergeThumbnailCache.instance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sourceById = {for (final source in _sources) source.id: source};
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(l10n.toolMerge),
        centerTitle: true,
        actions: [
          if (_sources.isNotEmpty)
            TextButton(
              onPressed: _working
                  ? null
                  : () => setState(() {
                      _sources.clear();
                      _pages.clear();
                    }),
              child: Text(l10n.mergeClear),
            ),
        ],
      ),
      body: Column(
        children: [
          if (_sources.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: theme.colorScheme.secondaryContainer.withValues(
                alpha: .72,
              ),
              child: Text(
                l10n.mergeDragHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ),
          Expanded(
            child: _sources.isEmpty
                ? Center(
                    child: OutlinedButton.icon(
                      onPressed: _addPdf,
                      icon: const Icon(Icons.add),
                      label: Text(l10n.addPdfFile),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 700 ? 4 : 2;
                      final entries = _showPages
                          ? _pages
                          : _sources.map((s) => _MergePage(s.id, -1)).toList();
                      return GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 28,
                          mainAxisSpacing: 18,
                          childAspectRatio: .68,
                        ),
                        itemCount: entries.length + 1,
                        itemBuilder: (context, index) {
                          if (index == entries.length) {
                            return _AddPdfTile(
                              onTap: _addingPdf ? null : () => _addPdf(),
                              label: l10n.addPdfFile,
                            );
                          }
                          final page = entries[index];
                          final source = sourceById[page.sourceId]!;
                          final tile = _showPages
                              ? _PageTile(
                                  key: ValueKey(
                                    '${page.sourceId}:${page.pageIndex}',
                                  ),
                                  source: source,
                                  page: page,
                                  onDelete: () => _deletePage(page),
                                )
                              : _SourceTile(
                                  key: ValueKey(source.id),
                                  source: source,
                                  onDelete: () => _deleteSource(source),
                                  pageCount: _pages
                                      .where((p) => p.sourceId == source.id)
                                      .length,
                                );
                          if (!_showPages) {
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                tile,
                                PositionedDirectional(
                                  end: -19,
                                  top: 0,
                                  bottom: 48,
                                  child: Align(
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: _InsertPdfButton(
                                      onTap: _addingPdf
                                          ? null
                                          : () => _addPdf(insertAt: index + 1),
                                      label: l10n.addPdfFile,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }
                          return DragTarget<int>(
                            onWillAcceptWithDetails: (details) =>
                                details.data != index,
                            onAcceptWithDetails: (details) =>
                                _movePage(details.data, index),
                            builder: (context, candidates, rejected) {
                              final child = tile;
                              return LongPressDraggable<int>(
                                data: index,
                                dragAnchorStrategy: pointerDragAnchorStrategy,
                                feedback: Material(
                                  elevation: 8,
                                  borderRadius: BorderRadius.circular(8),
                                  child: SizedBox(
                                    width: 150,
                                    height: 190,
                                    child: child,
                                  ),
                                ),
                                childWhenDragging: Opacity(
                                  opacity: .25,
                                  child: child,
                                ),
                                child: candidates.isEmpty
                                    ? child
                                    : DecoratedBox(
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: theme.colorScheme.primary,
                                            width: 3,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: child,
                                      ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 12),
          child: Row(
            children: [
              Switch(
                value: _showPages,
                onChanged: (value) => setState(() => _showPages = value),
              ),
              const SizedBox(width: 6),
              Expanded(child: Text(l10n.showPages)),
              FilledButton(
                onPressed: _pages.isEmpty || _working ? null : _merge,
                style: FilledButton.styleFrom(
                  shape: const StadiumBorder(),
                  minimumSize: const Size(92, 48),
                ),
                child: _working
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.toolMerge),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    super.key,
    required this.source,
    required this.onDelete,
    required this.pageCount,
  });
  final _MergeSource source;
  final VoidCallback onDelete;
  final int pageCount;

  @override
  Widget build(BuildContext context) => _MergeCard(
    name: source.name,
    subtitle:
        '$pageCount ${pageCount == 1 ? AppLocalizations.of(context).mergePage : AppLocalizations.of(context).mergePages}',
    onDelete: onDelete,
    path: source.path,
    pageIndex: 0,
  );
}

class _PageTile extends StatelessWidget {
  const _PageTile({
    super.key,
    required this.source,
    required this.page,
    required this.onDelete,
  });
  final _MergeSource source;
  final _MergePage page;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => _MergeCard(
    name: source.name,
    subtitle: '${AppLocalizations.of(context).mergePage} ${page.pageIndex + 1}',
    onDelete: onDelete,
    path: source.path,
    pageIndex: page.pageIndex,
  );
}

class _MergeCard extends StatelessWidget {
  const _MergeCard({
    required this.name,
    required this.subtitle,
    required this.path,
    required this.pageIndex,
    required this.onDelete,
  });
  final String name;
  final String subtitle;
  final String path;
  final int pageIndex;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.outlineVariant),
              borderRadius: BorderRadius.circular(9),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(color: theme.colorScheme.surface),
                  _MergeThumbnail(path: path, pageIndex: pageIndex),
                  PositionedDirectional(
                    top: 8,
                    end: 8,
                    child: Tooltip(
                      message: AppLocalizations.of(context).delete,
                      child: Material(
                        color: theme.colorScheme.scrim.withValues(alpha: .58),
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          onTap: onDelete,
                          borderRadius: BorderRadius.circular(8),
                          child: const SizedBox.square(
                            dimension: 42,
                            child: Icon(
                              Icons.delete_outline,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: double.infinity),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: theme.colorScheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onTertiaryContainer,
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _AddPdfTile extends StatelessWidget {
  const _AddPdfTile({required this.onTap, required this.label});
  final VoidCallback? onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: CustomPaint(
        painter: _DashedBorderPainter(theme.colorScheme.outline),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_circle_outline,
              size: 38,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _InsertPdfButton extends StatelessWidget {
  const _InsertPdfButton({required this.onTap, required this.label});
  final VoidCallback? onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: theme.colorScheme.surface,
        shape: const CircleBorder(),
        elevation: 2,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: 38,
            child: Icon(Icons.add, color: theme.colorScheme.primary, size: 24),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 7).clamp(0.0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += 12;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      color != oldDelegate.color;
}

class _MergeThumbnail extends StatelessWidget {
  const _MergeThumbnail({required this.path, required this.pageIndex});
  final String path;
  final int pageIndex;

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _MergeThumbnailCache.instance.render(path, pageIndex),
    builder: (context, snapshot) {
      if (snapshot.data == null)
        return const Center(
          child: Icon(Icons.picture_as_pdf_outlined, size: 42),
        );
      return Image.memory(
        snapshot.data!,
        fit: BoxFit.contain,
        gaplessPlayback: true,
      );
    },
  );
}

class _MergeThumbnailCache {
  _MergeThumbnailCache._();
  static final instance = _MergeThumbnailCache._();
  final Map<String, Future<pdfx.PdfDocument>> _documents = {};
  final Map<String, Future<Uint8List?>> _images = {};

  Future<Uint8List?> render(String path, int pageIndex) {
    final key = '$path#$pageIndex';
    final existing = _images.remove(key);
    if (existing != null) {
      _images[key] = existing;
      return existing;
    }
    final future = _render(path, pageIndex);
    _images[key] = future;
    while (_images.length > 48) {
      _images.remove(_images.keys.first);
    }
    return future;
  }

  Future<Uint8List?> _render(String path, int pageIndex) async {
    try {
      final document = await (_documents[path] ??= pdfx.PdfDocument.openFile(
        path,
      ));
      final page = await document.getPage(pageIndex + 1);
      try {
        final image = await page.render(
          width: page.width * .55,
          height: page.height * .55,
          format: pdfx.PdfPageImageFormat.jpeg,
          quality: 55,
        );
        return image?.bytes;
      } finally {
        await page.close();
      }
    } catch (_) {
      return null;
    }
  }

  void dispose() {
    for (final future in _documents.values) {
      future.then((document) => document.close());
    }
    _documents.clear();
    _images.clear();
  }
}
