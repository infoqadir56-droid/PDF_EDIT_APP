import 'package:material_ui/material_ui.dart';
import '../models/library_item.dart';
import 'widgets/pdf_reader_canvas.dart';

enum PdfEditorMode { annotate, edit, organize, fillSign }

typedef PdfCanvasGestureHandler =
    Future<void> Function(List<Offset> points, Size pageSize, int pageNumber);
typedef PdfCanvasSelection = ({Rect bounds, int page, Size pageSize});
typedef PdfCanvasPreviewHandler =
    Future<List<Rect>> Function(
      List<Offset> points,
      Size pageSize,
      int pageNumber,
    );

class PdfEditorScreen extends StatefulWidget {
  const PdfEditorScreen({
    super.key,
    required this.item,
    required this.mode,
    required this.toolbarBuilder,
    required this.onModeSelected,
    required this.onMore,
    this.onDone,
    this.selectedObjectBounds,
    this.selectedObjectPage,
    this.selectedObjectPageSize,
    this.textBlockSelections = const [],
    this.textBlockSelectionPage,
  });

  final LibraryItem item;
  final PdfEditorMode mode;
  final Widget Function(
    int pageCount,
    int currentPage,
    VoidCallback onChanged,
    ValueChanged<PdfCanvasGestureHandler?> onGestureHandlerChanged,
    ValueChanged<PdfCanvasSelection?> onSelectionChanged,
    ValueChanged<String> onGesturePreviewModeChanged,
    ValueChanged<PdfCanvasPreviewHandler?> onTextSelectionPreviewChanged,
  )
  toolbarBuilder;
  final ValueChanged<PdfEditorMode> onModeSelected;
  final VoidCallback onMore;
  final Future<void> Function()? onDone;
  final Rect? selectedObjectBounds;
  final int? selectedObjectPage;
  final Size? selectedObjectPageSize;
  final List<PdfCanvasSelection> textBlockSelections;
  final int? textBlockSelectionPage;

  @override
  State<PdfEditorScreen> createState() => _PdfEditorScreenState();
}

class _PdfEditorScreenState extends State<PdfEditorScreen> {
  int _pageCount = 0, _currentPage = 1, _revision = 0;
  PdfCanvasGestureHandler? _gestureHandler;
  PdfCanvasPreviewHandler? _textSelectionPreview;
  PdfCanvasSelection? _selection;
  String _gesturePreviewMode = 'none';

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
                  (selection) => setState(() => _selection = selection),
                  (mode) => setState(() => _gesturePreviewMode = mode),
                  (handler) => setState(() => _textSelectionPreview = handler),
                ),
                Expanded(
                  child: PdfReaderCanvas(
                    key: ValueKey(_revision),
                    filePath: widget.item.path,
                    showControls: false,
                    annotationAwareRenderer: true,
                    gesturePreviewMode: _gesturePreviewMode,
                    onTextSelectionPreview: _textSelectionPreview == null
                        ? null
                        : (page, points, size) =>
                              _textSelectionPreview!(points, size, page),
                    onPageCount: (count) => setState(() => _pageCount = count),
                    onPageChanged: (page) =>
                        setState(() => _currentPage = page),
                    selectedObjectBounds:
                        _selection?.bounds ?? widget.selectedObjectBounds,
                    selectedObjectPage:
                        _selection?.page ?? widget.selectedObjectPage,
                    selectedObjectPageSize:
                        _selection?.pageSize ?? widget.selectedObjectPageSize,
                    onPageGesture: _gestureHandler == null
                        ? null
                        : (page, points, size) async {
                            final handler = _gestureHandler;
                            if (handler != null) {
                              await handler(points, size, page);
                            }
                          },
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
        onPressed: () async {
          await widget.onDone?.call();
          if (mounted) Navigator.pop(context);
        },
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
