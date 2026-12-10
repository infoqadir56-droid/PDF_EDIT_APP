import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../controllers/pdf_editing_controller.dart';
import '../models/library_item.dart';
import '../l10n/generated/app_localizations.dart';
import 'pdf_ai_explain_sheet.dart';
import 'pdf_edit_actions.dart';
import 'pdf_editor_screen.dart';

class PdfEditScreen extends StatefulWidget {
  const PdfEditScreen({
    super.key,
    required this.item,
    required this.onModeSelected,
    required this.onMore,
  });
  final LibraryItem item;
  final ValueChanged<PdfEditorMode> onModeSelected;
  final VoidCallback onMore;
  @override
  State<PdfEditScreen> createState() => _PdfEditScreenState();
}

class _PdfEditScreenState extends State<PdfEditScreen> {
  bool _imageTab = false;
  String? _placementMode;
  String? _pendingImagePath;
  EditablePdfObject? _selectedObject;
  bool _selectionHandlerInstalled = false;
  VoidCallback? _onDocumentChanged;
  List<EditablePdfObject> _textBlocks = [];
  bool _textBlocksLoaded = false;

  @override
  Widget build(BuildContext context) => PdfEditorScreen(
    item: widget.item,
    mode: PdfEditorMode.edit,
    onModeSelected: widget.onModeSelected,
    onMore: widget.onMore,
    selectedObjectBounds: _selectedObject?.bounds,
    selectedObjectPage: _selectedObject == null ? null : _selectedPage,
    selectedObjectPageSize: _selectedObject?.pageSize,
    toolbarBuilder:
        (
          _,
          page,
          onChanged,
          onGestureHandlerChanged,
          _,
          onPreviewModeChanged,
          _,
        ) {
          _onDocumentChanged = onChanged;
          if (!_imageTab && !_textBlocksLoaded) {
            _textBlocksLoaded = true;
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _loadTextBlocks(page),
            );
          }
          if (!_selectionHandlerInstalled) {
            _selectionHandlerInstalled = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                onGestureHandlerChanged(_handleCanvasGesture);
                onPreviewModeChanged('none');
              }
            });
          }
          return _toolbar(context, page, onChanged, onGestureHandlerChanged);
        },
  );

  int? get _selectedPage =>
      _selectedObject == null ? null : _selectedPageNumber;
  int? _selectedPageNumber;

  Widget _toolbar(
    BuildContext context,
    int page,
    VoidCallback onChanged,
    ValueChanged<PdfCanvasGestureHandler?> onGestureHandlerChanged,
  ) => Column(
    children: [
      Container(
        height: 42,
        color: const Color(0xFFF5F5F5),
        child: Row(
          children: [
            _tab('Text', !_imageTab, () => setState(() => _imageTab = false)),
            _tab('Image', _imageTab, () => setState(() => _imageTab = true)),
          ],
        ),
      ),
      if (_placementMode != null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            _placementMode == 'text'
                ? 'Tap the page where you want the text'
                : 'Tap the page where you want the image',
            style: const TextStyle(color: Color(0xFF2F80ED)),
          ),
        )
      else
        SizedBox(
          height: 46,
          child: InkWell(
            onTap: () => _imageTab
                ? _chooseImage(onGestureHandlerChanged)
                : _startTextPlacement(onGestureHandlerChanged),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _imageTab ? Icons.image_outlined : Icons.text_fields_rounded,
                  color: const Color(0xFF2F80ED),
                ),
                const SizedBox(width: 9),
                Text(_imageTab ? 'Add Image' : 'Add Text'),
              ],
            ),
          ),
        ),
      if (!_imageTab && _textBlocks.isEmpty && _textBlocksLoaded)
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text(
            'No editable text on this page',
            style: TextStyle(color: Colors.black54),
          ),
        ),
      if (_selectedObject != null) _selectedObjectActions(page, onChanged),
    ],
  );

  Widget _selectedObjectActions(int page, VoidCallback onChanged) => SizedBox(
    height: 42,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_selectedObject!.type == 'text')
          TextButton.icon(
            onPressed: () => _editSelectedText(page, onChanged),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit'),
          ),
        TextButton.icon(
          onPressed: () => _deleteSelected(page, onChanged),
          icon: const Icon(Icons.delete_outline, size: 18),
          label: const Text('Delete'),
        ),
        TextButton(
          onPressed: () => setState(() {
            _selectedObject = null;
            _selectedPageNumber = null;
          }),
          child: const Text('Done'),
        ),
      ],
    ),
  );

  Future<void> _loadTextBlocks(int page) async {
    final blocks = await PdfEditingController.existingTextBlocks(
      widget.item.path,
      page,
    );
    if (mounted) setState(() => _textBlocks = blocks);
  }

  void _startTextPlacement(
    ValueChanged<PdfCanvasGestureHandler?> onGestureHandlerChanged,
  ) {
    setState(() {
      _placementMode = 'text';
      _selectedObject = null;
      _selectedPageNumber = null;
    });
    // Object placement and movement should never paint a finger trail.
    onGestureHandlerChanged(_handleCanvasGesture);
  }

  Future<void> _chooseImage(
    ValueChanged<PdfCanvasGestureHandler?> onGestureHandlerChanged,
  ) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result == null || result.files.single.path == null || !mounted) return;
    setState(() {
      _pendingImagePath = result.files.single.path;
      _placementMode = 'image';
      _selectedObject = null;
      _selectedPageNumber = null;
    });
    onGestureHandlerChanged(_handleCanvasGesture);
  }

  Future<void> _handleCanvasGesture(
    List<Offset> points,
    Size renderedPageSize,
    int pageNumber,
  ) async {
    final pageContext = context;
    if (!mounted || points.isEmpty) return;
    final pageSize = await PdfEditingController.pageSize(
      widget.item.path,
      pageNumber,
    );
    final scaleX = pageSize.width / renderedPageSize.width;
    final scaleY = pageSize.height / renderedPageSize.height;
    Offset toPdfPoint(Offset point) =>
        Offset(point.dx * scaleX, point.dy * scaleY);
    final pagePoints = points.map(toPdfPoint).toList();

    if (!_imageTab && _placementMode == null && _selectedObject == null) {
      final blocks = await PdfEditingController.existingTextBlocks(
        widget.item.path,
        pageNumber,
      );
      final point = pagePoints.first;
      EditablePdfObject? hit;
      for (final b in blocks.reversed) {
        if (b.bounds.inflate(4).contains(point)) {
          hit = b;
          break;
        }
      }
      if (hit != null) {
        _showTextMenu(hit, pageNumber);
        return;
      }
    }

    if (_placementMode == 'text') {
      if (!pageContext.mounted) return;
      final text = await askForText(pageContext, title: 'Text', hint: 'Type text');
      if (text == null || !pageContext.mounted) return;
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      await runPdfEdit(
        pageContext,
        () => PdfEditingController.addTextAt(
          widget.item.path,
          pageNumber,
          text,
          id,
          pagePoints.first,
        ),
        _onDocumentChanged ?? () {},
      );
      if (!pageContext.mounted) return;
      _placementMode = null;
      await _refreshSelection(pageNumber, id);
      return;
    }

    if (_placementMode == 'image') {
      final imagePath = _pendingImagePath;
      if (imagePath == null) return;
      if (!pageContext.mounted) return;
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      await runPdfEdit(
        pageContext,
        () => PdfEditingController.addImageAt(
          widget.item.path,
          pageNumber,
          imagePath,
          id,
          pagePoints.first,
        ),
        _onDocumentChanged ?? () {},
      );
      if (!pageContext.mounted) return;
      _placementMode = null;
      _pendingImagePath = null;
      await _refreshSelection(pageNumber, id);
      return;
    }

    final selected = _selectedObject;
    if (points.length > 1 &&
        selected != null &&
        _selectedPageNumber == pageNumber) {
      final start = pagePoints.first;
      final end = pagePoints.last;
      final threshold = 18 * scaleX;
      final resizeHandle =
          (start - selected.bounds.bottomRight).distance <= threshold * 1.5;
      Rect nextBounds;
      if (resizeHandle) {
        final ratio = selected.bounds.width / selected.bounds.height;
        final wantedWidth = (end.dx - selected.bounds.left).abs();
        final wantedHeight = (end.dy - selected.bounds.top).abs();
        final width =
            (wantedWidth / selected.bounds.width >=
                wantedHeight / selected.bounds.height)
            ? wantedWidth
            : wantedHeight * ratio;
        final maxWidth = (pageSize.height - selected.bounds.top) * ratio;
        final boundedWidth = width
            .clamp(
              36.0,
              pageSize.width - selected.bounds.left < maxWidth
                  ? pageSize.width - selected.bounds.left
                  : maxWidth,
            )
            .toDouble();
        final height = (boundedWidth / ratio).toDouble();
        nextBounds = Rect.fromLTWH(
          selected.bounds.left,
          selected.bounds.top,
          boundedWidth,
          height.clamp(24.0, pageSize.height - selected.bounds.top).toDouble(),
        );
      } else if (selected.bounds.inflate(threshold).contains(start)) {
        final delta = end - start;
        final left = (selected.bounds.left + delta.dx).clamp(
          0.0,
          pageSize.width - selected.bounds.width,
        );
        final top = (selected.bounds.top + delta.dy).clamp(
          0.0,
          pageSize.height - selected.bounds.height,
        );
        nextBounds = selected.bounds.shift(
          Offset(left - selected.bounds.left, top - selected.bounds.top),
        );
      } else {
        return;
      }
      await PdfEditingController.updateEditableObject(
        widget.item.path,
        pageNumber,
        selected.id,
        nextBounds,
      );
      _onDocumentChanged?.call();
      await _refreshSelection(pageNumber, selected.id);
      if (mounted) setState(() {});
      return;
    }

    final hit = await PdfEditingController.editableObjects(
      widget.item.path,
      pageNumber,
    );
    final point = pagePoints.first;
    EditablePdfObject? object;
    for (final candidate in hit.reversed) {
      if (candidate.bounds.contains(point)) {
        object = candidate;
        break;
      }
    }
    if (!mounted) return;
    setState(() {
      _selectedObject = object;
      _selectedPageNumber = object == null ? null : pageNumber;
    });
  }

  Future<void> _showTextMenu(EditablePdfObject block, int page) async {
    final pageContext = context;
    final l10n = AppLocalizations.of(pageContext);
    final action = await showMenu<String>(
      context: pageContext,
      position: RelativeRect.fromLTRB(
        40,
        MediaQuery.of(pageContext).size.height * .35,
        40,
        0,
      ),
      items: [
        const PopupMenuItem(value: 'edit', child: Text('Edit')),
        const PopupMenuItem(value: 'all', child: Text('Select All')),
        const PopupMenuItem(value: 'copy', child: Text('Copy Text')),
        PopupMenuItem(value: 'explain', child: Text(l10n.aiExplain)),
        const PopupMenuItem(value: 'delete', child: Text('Delete')),
      ],
    );
    if (!pageContext.mounted) return;
    if (action == 'copy') {
      await Clipboard.setData(ClipboardData(text: block.text));
      if (!pageContext.mounted) return;
      ScaffoldMessenger.of(
        pageContext,
      ).showSnackBar(const SnackBar(content: Text('Text copied')));
    }
    if (action == 'all') {
      await Clipboard.setData(ClipboardData(text: block.text));
    }
    if (action == 'explain') {
      if (!pageContext.mounted) return;
      await PdfAiExplainSheet.show(pageContext, block.text, page);
    }
    if (action == 'edit') {
      if (!pageContext.mounted) return;
      final c = TextEditingController(text: block.text);
      final value = await showDialog<String>(
        context: pageContext,
        builder: (ctx) => AlertDialog(
          title: const Text('Edit text'),
          content: TextField(controller: c, autofocus: true, maxLines: 5),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: const Text('Done'),
            ),
          ],
        ),
      );
      c.dispose();
      if (value != null && pageContext.mounted) {
        await PdfEditingController.removeTextBlock(
          widget.item.path,
          page,
          block,
        );
        await PdfEditingController.addTextAt(
          widget.item.path,
          page,
          value,
          'existing-${DateTime.now().microsecondsSinceEpoch}',
          block.bounds.topLeft,
        );
        _onDocumentChanged?.call();
        await _loadTextBlocks(page);
      }
    }
    if (action == 'delete') {
      await PdfEditingController.removeTextBlock(widget.item.path, page, block);
      _onDocumentChanged?.call();
      await _loadTextBlocks(page);
    }
  }

  Future<void> _refreshSelection(int page, String id) async {
    final objects = await PdfEditingController.editableObjects(
      widget.item.path,
      page,
    );
    if (!mounted) return;
    EditablePdfObject? selected;
    for (final object in objects) {
      if (object.id == id) {
        selected = object;
        break;
      }
    }
    setState(() {
      _selectedObject = selected;
      _selectedPageNumber = _selectedObject == null ? null : page;
    });
  }

  Future<void> _editSelectedText(int page, VoidCallback onChanged) async {
    final pageContext = context;
    final selected = _selectedObject;
    if (selected == null) return;
    if (!pageContext.mounted) return;
    final text = await askForText(
      pageContext,
      title: 'Edit text',
      hint: selected.text,
    );
    if (text == null || !pageContext.mounted) return;
    await runPdfEdit(
      pageContext,
      () => PdfEditingController.updateEditableObject(
        widget.item.path,
        page,
        selected.id,
        selected.bounds,
        text: text,
      ),
      onChanged,
    );
    await _refreshSelection(page, selected.id);
  }

  Future<void> _deleteSelected(int page, VoidCallback onChanged) async {
    final selected = _selectedObject;
    if (selected == null) return;
    await runPdfEdit(
      context,
      () => PdfEditingController.deleteEditableObject(
        widget.item.path,
        page,
        selected.id,
      ),
      onChanged,
    );
    if (mounted) {
      setState(() {
        _selectedObject = null;
        _selectedPageNumber = null;
      });
    }
  }

  Widget _tab(String label, bool selected, VoidCallback action) => Expanded(
    child: InkWell(
      onTap: action,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(label, style: const TextStyle(fontSize: 15)),
          const SizedBox(height: 8),
          Container(
            height: 2,
            width: 44,
            color: selected ? const Color(0xFF2F80ED) : Colors.transparent,
          ),
        ],
      ),
    ),
  );
}
