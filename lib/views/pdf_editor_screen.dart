import 'package:flutter/material.dart';
import '../models/library_item.dart';
import 'widgets/pdf_reader_canvas.dart';

enum PdfEditorMode { annotate, edit, organize, fillSign }

typedef PdfCanvasGestureHandler =
    Future<void> Function(List<Offset> points, Size viewportSize);

class PdfEditorScreen extends StatefulWidget {
  const PdfEditorScreen({
    super.key,
    required this.item,
    required this.mode,
    required this.toolbarBuilder,
    required this.onModeSelected,
    required this.onMore,
  });

  final LibraryItem item;
  final PdfEditorMode mode;
  final Widget Function(
    int pageCount,
    int currentPage,
    VoidCallback onChanged,
    ValueChanged<PdfCanvasGestureHandler?> onGestureHandlerChanged,
  )
  toolbarBuilder;
  final ValueChanged<PdfEditorMode> onModeSelected;
  final VoidCallback onMore;

  @override
  State<PdfEditorScreen> createState() => _PdfEditorScreenState();
}

class _PdfEditorScreenState extends State<PdfEditorScreen> {
  int _pageCount = 0, _currentPage = 1, _revision = 0;
  PdfCanvasGestureHandler? _gestureHandler;

  void _documentChanged() => setState(() => _revision++);

  String get _title => switch (widget.mode) {
    PdfEditorMode.annotate => 'Annotate',
    PdfEditorMode.edit => 'Edit',
    PdfEditorMode.organize => 'Organize Pages',
    PdfEditorMode.fillSign => 'Fill & Sign',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFAFAFA),
    body: SafeArea(
      child: Column(
        children: [
          _header(),
          Expanded(
            child: Column(
              children: [
                widget.toolbarBuilder(
                  _pageCount,
                  _currentPage,
                  _documentChanged,
                  (handler) => setState(() => _gestureHandler = handler),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => Stack(
                      children: [
                        Positioned.fill(
                          child: PdfReaderCanvas(
                            key: ValueKey(_revision),
                            filePath: widget.item.path,
                            showControls: false,
                            onPageCount: (count) =>
                                setState(() => _pageCount = count),
                            onPageChanged: (page) =>
                                setState(() => _currentPage = page),
                          ),
                        ),
                        if (_gestureHandler != null)
                          Positioned.fill(
                            child: _CanvasGestureLayer(
                              onGesture: (points) async {
                                final handler = _gestureHandler;
                                if (handler != null) {
                                  await handler(
                                    points,
                                    Size(
                                      constraints.maxWidth,
                                      constraints.maxHeight,
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _header() => SizedBox(
    height: 58,
    child: Row(
      children: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Done',
            style: TextStyle(
              color: Color(0xFF2F80ED),
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
        ),
        const Spacer(),
        PopupMenuButton<PdfEditorMode>(
          initialValue: widget.mode,
          onSelected: widget.onModeSelected,
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: PdfEditorMode.annotate,
              child: Text('Annotate'),
            ),
            PopupMenuItem(value: PdfEditorMode.edit, child: Text('Edit')),
            PopupMenuItem(
              value: PdfEditorMode.organize,
              child: Text('Organize Pages'),
            ),
            PopupMenuItem(
              value: PdfEditorMode.fillSign,
              child: Text('Fill & Sign'),
            ),
          ],
          child: Container(
            height: 44,
            constraints: const BoxConstraints(minWidth: 165),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFDDDDDD)),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 9),
                const Icon(Icons.unfold_more_rounded),
              ],
            ),
          ),
        ),
        const Spacer(),
        IconButton(
          onPressed: widget.onMore,
          icon: const Icon(Icons.more_horiz_rounded),
        ),
      ],
    ),
  );
}

class _CanvasGestureLayer extends StatefulWidget {
  const _CanvasGestureLayer({required this.onGesture});
  final Future<void> Function(List<Offset> points) onGesture;

  @override
  State<_CanvasGestureLayer> createState() => _CanvasGestureLayerState();
}

class _CanvasGestureLayerState extends State<_CanvasGestureLayer> {
  final List<Offset> _points = [];

  void _finish() {
    if (_points.isNotEmpty) widget.onGesture(List.of(_points));
    setState(_points.clear);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapUp: (details) => widget.onGesture([details.localPosition]),
    onPanStart: (details) => setState(
      () => _points
        ..clear()
        ..add(details.localPosition),
    ),
    onPanUpdate: (details) =>
        setState(() => _points.add(details.localPosition)),
    onPanEnd: (_) => _finish(),
    child: CustomPaint(
      painter: _GesturePreviewPainter(_points),
      child: const SizedBox.expand(),
    ),
  );
}

class _GesturePreviewPainter extends CustomPainter {
  const _GesturePreviewPainter(this.points);
  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final paint = Paint()
      ..color = const Color(0xAA2F80ED)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _GesturePreviewPainter oldDelegate) => true;
}
