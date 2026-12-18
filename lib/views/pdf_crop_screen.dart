import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart' as pdfx;

import '../controllers/library_controller.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/library_item.dart';
import '../services/crop_pdf_service.dart';
import 'pdf_workspace_page.dart';

class PdfCropScreen extends StatefulWidget {
  const PdfCropScreen({
    super.key,
    required this.filePath,
    required this.controller,
  });
  final String filePath;
  final LibraryController controller;

  @override
  State<PdfCropScreen> createState() => _PdfCropScreenState();
}

class _PdfCropScreenState extends State<PdfCropScreen> {
  late final Future<pdfx.PdfDocument> _previewDocument =
      pdfx.PdfDocument.openFile(widget.filePath);
  final Map<int, Future<Uint8List?>> _images = {};
  final List<Size> _pageSizes = [];
  final List<Rect> _crops = [];
  int _page = 0;
  bool _applyAll = false;
  bool _loading = true;
  bool _saving = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadDocument();
  }

  Future<void> _loadDocument() async {
    try {
      final sizes = await CropPdfService.pageSizes(widget.filePath);
      for (final dimensions in sizes) {
        final size = Size(dimensions[0], dimensions[1]);
        if (size.width <= 0 || size.height <= 0)
          throw const FormatException('Invalid page size.');
        _pageSizes.add(size);
        _crops.add(Offset.zero & size);
      }
      if (_pageSizes.isEmpty) throw const FormatException('PDF has no pages.');
      if (mounted) setState(() => _loading = false);
    } catch (error) {
      if (mounted)
        setState(() {
          _error = error;
          _loading = false;
        });
    }
  }

  Future<Uint8List?> _render(int index) {
    final cached = _images.remove(index);
    if (cached != null) {
      _images[index] = cached;
      return cached;
    }
    final future = _renderPage(index);
    _images[index] = future;
    while (_images.length > 3) {
      _images.remove(_images.keys.first);
    }
    return future;
  }

  Future<Uint8List?> _renderPage(int index) async {
    final document = await _previewDocument;
    final page = await document.getPage(index + 1);
    try {
      final size = _pageSizes[index];
      final image = await page.render(
        width: size.width * 1.5,
        height: size.height * 1.5,
        format: pdfx.PdfPageImageFormat.jpeg,
        quality: 84,
      );
      return image?.bytes;
    } finally {
      await page.close();
    }
  }

  @override
  void dispose() {
    _images.clear();
    _previewDocument.then((document) => document.close()).catchError((_) {});
    super.dispose();
  }

  void _restore() =>
      setState(() => _crops[_page] = Offset.zero & _pageSizes[_page]);

  Rect _mapCrop(Rect crop, Size from, Size to) {
    final left = crop.left / from.width * to.width;
    final top = crop.top / from.height * to.height;
    final width = (crop.width / from.width * to.width)
        .clamp(1.0, to.width)
        .toDouble();
    final height = (crop.height / from.height * to.height)
        .clamp(1.0, to.height)
        .toDouble();
    return Rect.fromLTWH(
      left.clamp(0.0, to.width - width).toDouble(),
      top.clamp(0.0, to.height - height).toDouble(),
      width,
      height,
    );
  }

  Future<void> _crop() async {
    if (_saving || _pageSizes.isEmpty) return;
    setState(() => _saving = true);
    final overlay = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    String? tempPath;
    try {
      final rects = List<Rect>.of(_crops);
      if (_applyAll) {
        for (var i = 0; i < rects.length; i++) {
          rects[i] = _mapCrop(_crops[_page], _pageSizes[_page], _pageSizes[i]);
        }
      }
      final temp = await getTemporaryDirectory();
      tempPath =
          '${temp.path}${Platform.pathSeparator}crop_${DateTime.now().microsecondsSinceEpoch}.pdf';
      await CropPdfService.crop(
        sourcePath: widget.filePath,
        outputPath: tempPath,
        cropRects: rects,
      );
      final sourceName = File(widget.filePath).uri.pathSegments.last;
      final extension = sourceName.lastIndexOf('.');
      final stem = extension > 0
          ? sourceName.substring(0, extension)
          : sourceName;
      final outputName = '${stem}_cropped.pdf';
      final previousIds = widget.controller.items
          .map((item) => item.id)
          .toSet();
      await widget.controller.addGeneratedFile(tempPath, outputName);
      LibraryItem? saved;
      for (final item in widget.controller.items) {
        if (!previousIds.contains(item.id) && item.kind == 'pdf') {
          saved = item;
          break;
        }
      }
      if (!mounted) return;
      Navigator.of(context).pop(); // progress
      await overlay;
      final outputItem = saved;
      if (outputItem == null)
        throw StateError('The cropped PDF was not added to the library.');
      Navigator.of(context).pop();
      await Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => PdfWorkspacePage(item: outputItem),
      ));
    } catch (error) {
      if (mounted) {
        Navigator.of(context).pop();
        await overlay;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).cropFailure)),
        );
      }
    } finally {
      if (tempPath != null) {
        try {
          await File(tempPath).delete();
        } catch (_) {}
      }
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final pageCount = _pageSizes.length;
    final size = pageCount == 0 ? Size.zero : _pageSizes[_page];
    final crop = pageCount == 0 ? Rect.zero : _crops[_page];
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Expanded(
                    child: Text(
                      l.toolCropPages,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _loading || _error != null ? null : _restore,
                    child: Text(l.cropRestore),
                  ),
                ],
              ),
            ),
            if (!_loading && _error == null && pageCount > 0)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Text(l.cropPage),
                    IconButton(
                      onPressed: _page > 0
                          ? () => setState(() => _page--)
                          : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text('${_page + 1} / $pageCount'),
                    IconButton(
                      onPressed: _page + 1 < pageCount
                          ? () => setState(() => _page++)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                    const Spacer(),
                    Text('W: ${crop.width.toStringAsFixed(0)} pt'),
                    const SizedBox(width: 8),
                    Text('H: ${crop.height.toStringAsFixed(0)} pt'),
                  ],
                ),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(child: Text(l.cropFailure))
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final scale = (constraints.maxWidth / size.width)
                            .clamp(0.0, constraints.maxHeight / size.height)
                            .toDouble();
                        final width = size.width * scale,
                            height = size.height * scale;
                        return ColoredBox(
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: Center(
                            child: SizedBox(
                              width: width,
                              height: height,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  FutureBuilder<Uint8List?>(
                                    key: ValueKey(_page),
                                    future: _render(_page),
                                    builder: (context, snapshot) =>
                                        snapshot.data == null
                                        ? const Center(
                                            child: CircularProgressIndicator(),
                                          )
                                        : Image.memory(
                                            snapshot.data!,
                                            fit: BoxFit.fill,
                                            gaplessPlayback: true,
                                          ),
                                  ),
                                  CustomPaint(
                                    painter: _CropShadePainter(
                                      crop,
                                      scale,
                                      theme.colorScheme.primary,
                                    ),
                                  ),
                                  Positioned(
                                    left: crop.left * scale,
                                    top: crop.top * scale,
                                    width: crop.width * scale,
                                    height: crop.height * scale,
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onPanUpdate: (details) =>
                                          _moveCrop(details.delta, scale),
                                    ),
                                  ),
                                  for (final handle in _CropHandle.values)
                                    _CropDragHandle(
                                      key: ValueKey('$_page-$handle'),
                                      point: handle.point(crop),
                                      scale: scale,
                                      onDelta: (delta) =>
                                          _resize(handle, delta, scale),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (_error == null && !_loading)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Switch(
                            value: _applyAll,
                            onChanged: (value) =>
                                setState(() => _applyAll = value),
                          ),
                          Flexible(child: Text(l.cropApplyAll)),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: _saving ? null : _crop,
                      child: Text(l.cropDone),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _resize(_CropHandle handle, Offset delta, double scale) {
    final rect = _crops[_page];
    final dx = delta.dx / scale, dy = delta.dy / scale;
    var left = rect.left,
        top = rect.top,
        right = rect.right,
        bottom = rect.bottom;
    if (handle.left) left = (left + dx).clamp(0.0, right - 16).toDouble();
    if (handle.right)
      right = (right + dx).clamp(left + 16, _pageSizes[_page].width).toDouble();
    if (handle.top) top = (top + dy).clamp(0.0, bottom - 16).toDouble();
    if (handle.bottom)
      bottom = (bottom + dy)
          .clamp(top + 16, _pageSizes[_page].height)
          .toDouble();
    setState(() => _crops[_page] = Rect.fromLTRB(left, top, right, bottom));
  }

  void _moveCrop(Offset delta, double scale) {
    final old = _crops[_page];
    final size = _pageSizes[_page];
    final left = (old.left + delta.dx / scale)
        .clamp(0.0, size.width - old.width)
        .toDouble();
    final top = (old.top + delta.dy / scale)
        .clamp(0.0, size.height - old.height)
        .toDouble();
    setState(
      () => _crops[_page] = Rect.fromLTWH(left, top, old.width, old.height),
    );
  }
}

enum _CropHandle {
  tl,
  tm,
  tr,
  mr,
  br,
  bm,
  bl,
  ml;

  bool get left => this == tl || this == bl || this == ml;
  bool get right => this == tr || this == br || this == mr;
  bool get top => this == tl || this == tm || this == tr;
  bool get bottom => this == bl || this == bm || this == br;
  Offset point(Rect r) => switch (this) {
    tl => r.topLeft,
    tm => Offset(r.center.dx, r.top),
    tr => r.topRight,
    mr => Offset(r.right, r.center.dy),
    br => r.bottomRight,
    bm => Offset(r.center.dx, r.bottom),
    bl => r.bottomLeft,
    ml => Offset(r.left, r.center.dy),
  };
}

class _CropDragHandle extends StatelessWidget {
  const _CropDragHandle({
    super.key,
    required this.point,
    required this.scale,
    required this.onDelta,
  });
  final Offset point;
  final double scale;
  final ValueChanged<Offset> onDelta;
  @override
  Widget build(BuildContext context) => Positioned(
    left: point.dx * scale - 12,
    top: point.dy * scale - 12,
    width: 24,
    height: 24,
    child: GestureDetector(
      onPanUpdate: (details) => onDelta(details.delta),
      child: const DecoratedBox(
        decoration: BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
      ),
    ),
  );
}

class _CropShadePainter extends CustomPainter {
  const _CropShadePainter(this.rect, this.scale, this.color);
  final Rect rect;
  final double scale;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final area = Rect.fromLTWH(
      rect.left * scale,
      rect.top * scale,
      rect.width * scale,
      rect.height * scale,
    );
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(area);
    canvas.drawPath(
      outside,
      Paint()..color = Colors.black.withValues(alpha: .48),
    );
    final border = Paint()
      ..color = color
      ..strokeWidth = 2;
    _dashedLine(canvas, area.topLeft, area.topRight, border);
    _dashedLine(canvas, area.topRight, area.bottomRight, border);
    _dashedLine(canvas, area.bottomRight, area.bottomLeft, border);
    _dashedLine(canvas, area.bottomLeft, area.topLeft, border);
  }

  void _dashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    final delta = end - start;
    final length = delta.distance;
    if (length == 0) return;
    final direction = delta / length;
    for (double offset = 0; offset < length; offset += 12) {
      final finish = (offset + 7).clamp(0.0, length).toDouble();
      canvas.drawLine(
        start + direction * offset,
        start + direction * finish,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_CropShadePainter old) =>
      rect != old.rect || scale != old.scale || color != old.color;
}
