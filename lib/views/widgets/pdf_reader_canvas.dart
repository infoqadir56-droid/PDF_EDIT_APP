import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart';
import 'package:pdfrx/pdfrx.dart' as pr;
import '../../models/pdf_view_settings.dart';

typedef PdfPageGestureHandler =
    Future<void> Function(int pageNumber, List<Offset> points, Size pageSize);
typedef PdfPageGesturePreviewHandler =
    Future<List<Rect>> Function(
      int pageNumber,
      List<Offset> points,
      Size pageSize,
    );
typedef PdfCanvasSelectionBox = ({Rect bounds, Size pageSize});

class PdfReaderCanvas extends StatefulWidget {
  const PdfReaderCanvas({
    super.key,
    required this.filePath,
    this.onPageChanged,
    this.onPageCount,
    this.onControllerReady,
    this.showControls = true,
    this.scrollDirection = Axis.vertical,
    this.pageBackground = Colors.white,
    this.brightness = 0,
    this.paperTheme = PdfPaperTheme.original,
    this.annotationAwareRenderer = false,
    this.onPageGesture,
    this.gesturePreviewMode = 'stroke',
    this.onTextSelectionPreview,
    this.selectedObjectBounds,
    this.selectedObjectPage,
    this.selectedObjectPageSize,
    this.textBlockSelections = const [],
    this.textBlockSelectionPage,
  });
  final String filePath;
  final ValueChanged<int>? onPageChanged;
  final ValueChanged<int>? onPageCount;
  final ValueChanged<PdfControllerPinch>? onControllerReady;
  final bool showControls;
  final Axis scrollDirection;
  final Color pageBackground;
  final double brightness;
  final PdfPaperTheme paperTheme;
  final bool annotationAwareRenderer;
  final PdfPageGestureHandler? onPageGesture;
  final String gesturePreviewMode;
  final PdfPageGesturePreviewHandler? onTextSelectionPreview;
  final Rect? selectedObjectBounds;
  final int? selectedObjectPage;
  final Size? selectedObjectPageSize;
  final List<PdfCanvasSelectionBox> textBlockSelections;
  final int? textBlockSelectionPage;
  @override
  State<PdfReaderCanvas> createState() => _PdfReaderCanvasState();
}

class _PdfReaderCanvasState extends State<PdfReaderCanvas> {
  PdfControllerPinch? _controller;
  late final pr.PdfViewerController _annotationController =
      pr.PdfViewerController();
  int _page = 1, _pageCount = 0;
  Object? _error;
  @override
  void initState() {
    super.initState();
    if (!widget.annotationAwareRenderer) {
      _controller = PdfControllerPinch(
        document: PdfDocument.openFile(widget.filePath),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller != null) {
          widget.onControllerReady?.call(_controller!);
        }
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: _error == null
            ? ColorFiltered(
                colorFilter: _viewFilter,
                child: widget.annotationAwareRenderer
                    ? pr.PdfViewer.file(
                        widget.filePath,
                        controller: _annotationController,
                        params: pr.PdfViewerParams(
                          margin: 0,
                          backgroundColor: widget.pageBackground,
                          annotationRenderingMode:
                              pr.PdfAnnotationRenderingMode.annotationAndForms,
                          onPageChanged: (page) {
                            if (page == null) return;
                            setState(() => _page = page);
                            widget.onPageChanged?.call(page);
                          },
                          onDocumentLoadFinished: (_, succeeded) {
                            if (!succeeded || !_annotationController.isReady) {
                              if (mounted) {
                                setState(
                                  () => _error = 'Could not load this PDF.',
                                );
                              }
                              return;
                            }
                            final count = _annotationController.pageCount;
                            if (mounted) setState(() => _pageCount = count);
                            widget.onPageCount?.call(count);
                          },
                          pageOverlaysBuilder: (context, pageRect, page) {
                            final overlays = <Widget>[];
                            if (widget.textBlockSelectionPage == page.pageNumber && widget.textBlockSelections.isNotEmpty) {
                              overlays.add(IgnorePointer(child: CustomPaint(painter: _TextBlockPainter(widget.textBlockSelections,pageRect.size),child: const SizedBox.expand())));
                            }
                            final bounds = widget.selectedObjectBounds;
                            final sourceSize = widget.selectedObjectPageSize;
                            if (bounds != null &&
                                sourceSize != null &&
                                widget.selectedObjectPage == page.pageNumber) {
                              overlays.add(
                                IgnorePointer(
                                  child: CustomPaint(
                                    painter: _SelectionOutlinePainter(
                                      bounds,
                                      sourceSize,
                                      pageRect.size,
                                    ),
                                    child: const SizedBox.expand(),
                                  ),
                                ),
                              );
                            }
                            if (widget.onPageGesture != null) {
                              overlays.add(
                                _PdfPageGestureLayer(
                                  key: ValueKey('gesture-${page.pageNumber}'),
                                  previewMode: widget.gesturePreviewMode,
                                  onPreview:
                                      widget.onTextSelectionPreview == null
                                      ? null
                                      : (points, size) =>
                                            widget.onTextSelectionPreview!(
                                              page.pageNumber,
                                              points,
                                              size,
                                            ),
                                  onGesture: (points, size) =>
                                      widget.onPageGesture!(
                                        page.pageNumber,
                                        points,
                                        size,
                                      ),
                                ),
                              );
                            }
                            return overlays;
                          },
                        ),
                      )
                    : PdfViewPinch(
                        controller: _controller!,
                        scrollDirection: widget.scrollDirection,
                        backgroundDecoration: BoxDecoration(
                          color: widget.pageBackground,
                        ),
                        onPageChanged: (page) {
                          setState(() => _page = page);
                          widget.onPageChanged?.call(page);
                        },
                        onDocumentLoaded: (document) {
                          setState(() => _pageCount = document.pagesCount);
                          widget.onPageCount?.call(document.pagesCount);
                        },
                        onDocumentError: (error) =>
                            setState(() => _error = error),
                      ),
              )
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.picture_as_pdf_rounded,
                        size: 48,
                        color: Color(0xFFD75D57),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Could not display this PDF',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'The file may be damaged or protected.\n$_error',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
      if (widget.showControls && _pageCount > 1)
        Container(
          height: 46,
          color: Colors.white,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: _page > 1
                    ? () => _controller!.previousPage(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                      )
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Text(
                '$_page / $_pageCount',
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              IconButton(
                onPressed: _page < _pageCount
                    ? () => _controller!.nextPage(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                      )
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
    ],
  );

  ColorFilter get _viewFilter {
    final b = widget.brightness * 255;
    final matrix = switch (widget.paperTheme) {
      PdfPaperTheme.night => <double>[
        -1,
        0,
        0,
        0,
        255 + b,
        0,
        -1,
        0,
        0,
        255 + b,
        0,
        0,
        -1,
        0,
        255 + b,
        0,
        0,
        0,
        1,
        0,
      ],
      PdfPaperTheme.sepia => <double>[
        0.393,
        0.769,
        0.189,
        0,
        b,
        0.349,
        0.686,
        0.168,
        0,
        b,
        0.272,
        0.534,
        0.131,
        0,
        b,
        0,
        0,
        0,
        1,
        0,
      ],
      PdfPaperTheme.green => <double>[
        0.9,
        0.08,
        0,
        0,
        b,
        0.04,
        0.92,
        0.04,
        0,
        b,
        0,
        0.08,
        0.9,
        0,
        b,
        0,
        0,
        0,
        1,
        0,
      ],
      _ => <double>[1, 0, 0, 0, b, 0, 1, 0, 0, b, 0, 0, 1, 0, b, 0, 0, 0, 1, 0],
    };
    return ColorFilter.matrix(matrix);
  }
}

class _TextBlockPainter extends CustomPainter {
  const _TextBlockPainter(this.blocks,this.size);
  final List<PdfCanvasSelectionBox> blocks; final Size size;
  @override void paint(Canvas canvas,Size ignored){final p=Paint()..color=const Color(0xFF55A6D8)..strokeWidth=1.2..style=PaintingStyle.stroke; for(final b in blocks){canvas.drawRect(Rect.fromLTRB(b.bounds.left*size.width/b.pageSize.width,b.bounds.top*size.height/b.pageSize.height,b.bounds.right*size.width/b.pageSize.width,b.bounds.bottom*size.height/b.pageSize.height),p);}}
  @override bool shouldRepaint(covariant _TextBlockPainter old)=>true;
}

class _PdfPageGestureLayer extends StatefulWidget {
  const _PdfPageGestureLayer({
    super.key,
    required this.onGesture,
    required this.previewMode,
    this.onPreview,
  });

  final Future<void> Function(List<Offset> points, Size pageSize) onGesture;
  final String previewMode;
  final Future<List<Rect>> Function(List<Offset>, Size)? onPreview;

  @override
  State<_PdfPageGestureLayer> createState() => _PdfPageGestureLayerState();
}

class _PdfPageGestureLayerState extends State<_PdfPageGestureLayer> {
  final List<Offset> _points = [];
  List<Rect> _selectionRects = const [];
  int _previewRevision = 0;

  Future<void> _updatePreview(Size size) async {
    final callback = widget.onPreview;
    if (widget.previewMode != 'text-selection' ||
        callback == null ||
        _points.isEmpty) {
      return;
    }
    final revision = ++_previewRevision;
    final rects = await callback(List<Offset>.of(_points), size);
    if (mounted && revision == _previewRevision) {
      setState(() => _selectionRects = rects);
    }
  }

  Future<void> _finish(Size size) async {
    if (_points.isEmpty) return;
    final points = List<Offset>.of(_points);
    setState(_points.clear);
    setState(() => _selectionRects = const []);
    _previewRevision++;
    await widget.onGesture(points, size);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) => widget.onGesture([details.localPosition], size),
        onPanStart: (details) {
          setState(
            () => _points
              ..clear()
              ..add(details.localPosition),
          );
          _updatePreview(size);
        },
        onPanUpdate: (details) {
          setState(() => _points.add(details.localPosition));
          _updatePreview(size);
        },
        onPanEnd: (_) => _finish(size),
        child: CustomPaint(
          painter: _PdfGesturePreviewPainter(
            _points,
            widget.previewMode,
            _selectionRects,
          ),
          child: const SizedBox.expand(),
        ),
      );
    },
  );
}

class _PdfGesturePreviewPainter extends CustomPainter {
  const _PdfGesturePreviewPainter(
    this.points,
    this.previewMode,
    this.selectionRects,
  );
  final List<Offset> points;
  final String previewMode;
  final List<Rect> selectionRects;

  @override
  void paint(Canvas canvas, Size size) {
    if (previewMode == 'none') return;
    if (previewMode == 'text-selection') {
      final paint = Paint()
        ..color = const Color(0x8057A9F8)
        ..style = PaintingStyle.fill;
      for (final rect in selectionRects) {
        canvas.drawRect(rect, paint);
      }
      return;
    }
    if (points.length < 2) return;
    final paint = Paint()
      ..color = const Color(0xAA2F80ED)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    if (previewMode == 'rectangle') {
      canvas.drawRect(Rect.fromPoints(points.first, points.last), paint);
    } else {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PdfGesturePreviewPainter oldDelegate) => true;
}

class _SelectionOutlinePainter extends CustomPainter {
  const _SelectionOutlinePainter(this.bounds, this.sourceSize, this.pageSize);

  final Rect bounds;
  final Size sourceSize;
  final Size pageSize;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTRB(
      bounds.left * pageSize.width / sourceSize.width,
      bounds.top * pageSize.height / sourceSize.height,
      bounds.right * pageSize.width / sourceSize.width,
      bounds.bottom * pageSize.height / sourceSize.height,
    );
    final border = Paint()
      ..color = const Color(0xFF2F80ED)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawRect(rect, border);
    final fill = Paint()..color = Colors.white;
    final stroke = Paint()
      ..color = const Color(0xFF2F80ED)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final points = <Offset>[
      rect.topLeft, Offset(rect.center.dx, rect.top), rect.topRight,
      Offset(rect.right, rect.center.dy), rect.bottomRight,
      Offset(rect.center.dx, rect.bottom), rect.bottomLeft,
      Offset(rect.left, rect.center.dy),
    ];
    for (final point in points) {
      canvas.drawCircle(point, 6, fill);
      canvas.drawCircle(point, 6, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _SelectionOutlinePainter oldDelegate) =>
      oldDelegate.bounds != bounds ||
      oldDelegate.sourceSize != sourceSize ||
      oldDelegate.pageSize != pageSize;
}
