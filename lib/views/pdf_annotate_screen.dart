import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../controllers/pdf_editing_controller.dart';
import '../models/library_item.dart';
import '../l10n/generated/app_localizations.dart';
import 'pdf_ai_explain_sheet.dart';
import 'pdf_edit_actions.dart';
import 'pdf_editor_screen.dart';

class PdfAnnotateScreen extends StatelessWidget {
  const PdfAnnotateScreen({
    super.key,
    required this.item,
    required this.onModeSelected,
    required this.onMore,
  });
  final LibraryItem item;
  final ValueChanged<PdfEditorMode> onModeSelected;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) => PdfEditorScreen(
    item: item,
    mode: PdfEditorMode.annotate,
    onModeSelected: onModeSelected,
    onMore: onMore,
    toolbarBuilder:
        (
          _,
          page,
          onChanged,
          onGestureHandlerChanged,
          onSelectionChanged,
          onGesturePreviewModeChanged,
          onTextSelectionPreviewChanged,
        ) => _AnnotateToolbar(
          item: item,
          page: page,
          onChanged: onChanged,
          onGestureHandlerChanged: onGestureHandlerChanged,
          onSelectionChanged: onSelectionChanged,
          onGesturePreviewModeChanged: onGesturePreviewModeChanged,
          onTextSelectionPreviewChanged: onTextSelectionPreviewChanged,
        ),
  );
}

class _AnnotateToolbar extends StatefulWidget {
  const _AnnotateToolbar({
    required this.item,
    required this.page,
    required this.onChanged,
    required this.onGestureHandlerChanged,
    required this.onSelectionChanged,
    required this.onGesturePreviewModeChanged,
    required this.onTextSelectionPreviewChanged,
  });
  final LibraryItem item;
  final int page;
  final VoidCallback onChanged;
  final ValueChanged<PdfCanvasGestureHandler?> onGestureHandlerChanged;
  final ValueChanged<PdfCanvasSelection?> onSelectionChanged;
  final ValueChanged<String> onGesturePreviewModeChanged;
  final ValueChanged<PdfCanvasPreviewHandler?> onTextSelectionPreviewChanged;

  @override
  State<_AnnotateToolbar> createState() => _AnnotateToolbarState();
}

class _AnnotateToolbarState extends State<_AnnotateToolbar> {
  String? _selected;
  Color _color = const Color(0xFFFFEB00);
  EditablePdfObject? _selectedObject;
  int? _selectedObjectPage;

  static const _tools = <(IconData, String)>[
    (Icons.highlight_rounded, 'Highlight'),
    (Icons.format_underline_rounded, 'Underline'),
    (Icons.format_strikethrough_rounded, 'Strikethrough'),
    (Icons.copy_rounded, 'Copy'),
    (Icons.edit_outlined, 'Pen'),
    (Icons.draw_outlined, 'Pencil'),
    (Icons.cleaning_services_outlined, 'Eraser'),
    (Icons.chat_bubble_outline_rounded, 'Comment'),
    (Icons.crop_square_rounded, 'Shape'),
    (Icons.auto_awesome_outlined, 'Explain'),
  ];

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1C1D20) : const Color(0xFFF4F4F4),
        border: Border(
          bottom: BorderSide(color: dark ? Colors.white12 : Colors.black12),
        ),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final (icon, label) in _tools) ...[
            _tool(icon, label, dark),
            if (_selected == label &&
                label != 'Eraser' &&
                label != 'Copy' &&
                label != 'Explain')
              _colorButton(dark),
          ],
          if (_selectedObject != null)
            if (_selectedObject!.type == 'comment' ||
                _selectedObject!.type == 'text')
              IconButton(
                tooltip: 'Edit selected text',
                onPressed: _editSelectedObject,
                icon: const Icon(Icons.edit_outlined),
              ),
          if (_selectedObject != null)
            IconButton(
              tooltip: 'Delete selected object',
              onPressed: () async {
                final selected = _selectedObject!;
                final page = _selectedObjectPage!;
                await runPdfEdit(
                  context,
                  () => PdfEditingController.deleteEditableObject(
                    widget.item.path,
                    page,
                    selected.id,
                  ),
                  widget.onChanged,
                );
                if (!mounted) return;
                setState(() {
                  _selectedObject = null;
                  _selectedObjectPage = null;
                });
                widget.onSelectionChanged(null);
              },
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          IconButton(
            tooltip: 'Undo',
            onPressed: () => _undo(context),
            icon: Icon(
              Icons.undo_rounded,
              color: dark ? Colors.white70 : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tool(IconData icon, String label, bool dark) {
    final selected = _selected == label;
    final displayLabel = label == 'Explain'
        ? AppLocalizations.of(context).aiExplain
        : label;
    return Tooltip(
      message: displayLabel,
      child: InkWell(
        onTap: () => _selectTool(label),
        child: Container(
          width: 48,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: selected ? const Color(0x332F80ED) : Colors.transparent,
            border: Border(
              bottom: BorderSide(
                color: selected ? const Color(0xFF2F80ED) : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                icon,
                size: 23,
                color: selected
                    ? const Color(0xFF2F80ED)
                    : dark
                    ? Colors.white70
                    : const Color(0xFF60656D),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _colorButton(bool dark) => InkWell(
    onTap: () => _chooseColor(),
    child: Container(
      width: 42,
      height: 52,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF25272B) : const Color(0xFFE8EDF4),
        border: const Border(
          bottom: BorderSide(color: Color(0xFF2F80ED), width: 2),
        ),
      ),
      child: Center(
        child: Container(
          width: 25,
          height: 25,
          decoration: BoxDecoration(
            color: _color,
            shape: BoxShape.circle,
            border: Border.all(color: dark ? Colors.white : Colors.black26),
          ),
        ),
      ),
    ),
  );

  void _selectTool(String tool) {
    setState(() {
      _selected = tool;
      _selectedObject = null;
      _selectedObjectPage = null;
    });
    widget.onSelectionChanged(null);
    widget.onGesturePreviewModeChanged(
      tool == 'Eraser'
          ? 'none'
          : tool == 'Shape'
          ? 'rectangle'
          : const {
              'Highlight',
              'Underline',
              'Strikethrough',
              'Copy',
              'Explain',
            }.contains(tool)
          ? 'text-selection'
          : 'stroke',
    );
    widget.onGestureHandlerChanged(
      (points, size, pageNumber) =>
          _applyGesture(tool, points, size, pageNumber),
    );
    widget.onTextSelectionPreviewChanged(
      const {
            'Highlight',
            'Underline',
            'Strikethrough',
            'Copy',
            'Explain',
          }.contains(tool)
          ? _previewTextSelection
          : null,
    );
  }

  Future<List<Rect>> _previewTextSelection(
    List<Offset> points,
    Size renderedSize,
    int pageNumber,
  ) async {
    final selection = await PdfEditingController.selectText(
      widget.item.path,
      pageNumber,
      points,
      renderedSize,
    );
    final pageSize = await PdfEditingController.pageSize(
      widget.item.path,
      pageNumber,
    );
    return selection.bounds
        .map(
          (rect) => Rect.fromLTRB(
            rect.left * renderedSize.width / pageSize.width,
            rect.top * renderedSize.height / pageSize.height,
            rect.right * renderedSize.width / pageSize.width,
            rect.bottom * renderedSize.height / pageSize.height,
          ),
        )
        .toList();
  }

  Future<void> _applyGesture(
    String tool,
    List<Offset> points,
    Size size,
    int pageNumber,
  ) async {
    final pageContext = context;
    if (!mounted) return;
    if (tool == 'Explain') {
      final selection = await PdfEditingController.selectText(
        widget.item.path,
        pageNumber,
        points,
        size,
      );
      if (!pageContext.mounted) return;
      if (selection.text.trim().isNotEmpty) {
        await PdfAiExplainSheet.show(pageContext, selection.text, pageNumber);
      }
      return;
    }
    if (tool == 'Copy') {
      final selection = await PdfEditingController.selectText(
        widget.item.path,
        pageNumber,
        points,
        size,
      );
      if (selection.text.isNotEmpty) {
        await Clipboard.setData(ClipboardData(text: selection.text));
        if (!pageContext.mounted) return;
        ScaffoldMessenger.of(
          pageContext,
        ).showSnackBar(const SnackBar(content: Text('Selected text copied')));
      }
      return;
    }
    final objects = await PdfEditingController.editableObjects(
      widget.item.path,
      pageNumber,
    );
    final selected = _selectedObject;
    final pdfPageSize = await PdfEditingController.pageSize(
      widget.item.path,
      pageNumber,
    );
    Offset toPdf(Offset point) => Offset(
      point.dx * pdfPageSize.width / size.width,
      point.dy * pdfPageSize.height / size.height,
    );
    final pdfPoints = points.map(toPdf).toList();
    if (selected != null &&
        _selectedObjectPage == pageNumber &&
        points.length > 1) {
      final start = pdfPoints.first;
      final end = pdfPoints.last;
      final handleRadius = 20 * pdfPageSize.width / size.width;
      final bounds = selected.bounds;
      final Rect moved;
      if ((start - bounds.bottomRight).distance < handleRadius) {
        moved = Rect.fromLTRB(
          bounds.left,
          bounds.top,
          end.dx.clamp(bounds.left + 24, pdfPageSize.width).toDouble(),
          end.dy.clamp(bounds.top + 20, pdfPageSize.height).toDouble(),
        );
      } else if (bounds.inflate(handleRadius).contains(start)) {
        final left = (bounds.left + end.dx - start.dx).clamp(
          0.0,
          pdfPageSize.width - bounds.width,
        );
        final top = (bounds.top + end.dy - start.dy).clamp(
          0.0,
          pdfPageSize.height - bounds.height,
        );
        moved = bounds.shift(Offset(left - bounds.left, top - bounds.top));
      } else {
        return;
      }
      await PdfEditingController.updateEditableObject(
        widget.item.path,
        pageNumber,
        selected.id,
        moved,
      );
      widget.onChanged();
      await _refreshObject(pageNumber, selected.id);
      return;
    }
    if (points.length == 1) {
      EditablePdfObject? hit;
      for (final object in objects.reversed) {
        if (object.bounds.contains(pdfPoints.first)) {
          hit = object;
          break;
        }
      }
      if (hit != null) {
        setState(() {
          _selectedObject = hit;
          _selectedObjectPage = pageNumber;
        });
        widget.onSelectionChanged((
          bounds: hit.bounds,
          page: pageNumber,
          pageSize: hit.pageSize,
        ));
        return;
      } else if (_selectedObject != null) {
        setState(() {
          _selectedObject = null;
          _selectedObjectPage = null;
        });
        widget.onSelectionChanged(null);
      }
    }
    String? text;
    if (tool == 'Comment') {
      if (!pageContext.mounted) return;
      text = await askForText(
        pageContext,
        title: tool == 'Comment' ? 'Add a note' : 'Add text',
        hint: tool == 'Comment' ? 'Write your note' : 'Write your note',
      );
      if (text == null || !pageContext.mounted) return;
    }
    final objectId = (tool == 'Comment' || tool == 'Shape')
        ? DateTime.now().microsecondsSinceEpoch.toString()
        : null;
    if (!pageContext.mounted) return;
    await runPdfEdit(
      pageContext,
      () => PdfEditingController.applyAnnotationGesture(
        widget.item.path,
        pageNumber,
        tool,
        points,
        size,
        _color,
        text: text,
        objectId: objectId,
      ),
      widget.onChanged,
    );
    if (objectId != null && mounted) {
      await _refreshObject(pageNumber, objectId);
    }
  }

  Future<void> _refreshObject(int pageNumber, String id) async {
    final objects = await PdfEditingController.editableObjects(
      widget.item.path,
      pageNumber,
    );
    if (!mounted) return;
    EditablePdfObject? match;
    for (final object in objects) {
      if (object.id == id) {
        match = object;
        break;
      }
    }
    setState(() {
      _selectedObject = match;
      _selectedObjectPage = match == null ? null : pageNumber;
    });
    widget.onSelectionChanged(
      match == null
          ? null
          : (bounds: match.bounds, page: pageNumber, pageSize: match.pageSize),
    );
  }

  Future<void> _editSelectedObject() async {
    final pageContext = context;
    final selected = _selectedObject;
    final page = _selectedObjectPage;
    if (selected == null || page == null) return;
    if (!pageContext.mounted) return;
    final text = await askForText(
      pageContext,
      title: selected.type == 'comment' ? 'Edit comment' : 'Edit text',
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
      widget.onChanged,
    );
    await _refreshObject(page, selected.id);
  }

  Future<void> _chooseColor() async {
    const colors = <Color>[
      Color(0xFFF44336),
      Color(0xFFFF9800),
      Color(0xFFFFEB3B),
      Color(0xFF66E94D),
      Color(0xFF2196F3),
      Color(0xFF9575CD),
      Color(0xFFE5E5E5),
      Colors.black,
    ];
    final selected = await showModalBottomSheet<Color>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Color · ${_selected ?? "Annotation"}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 22),
              Wrap(
                spacing: 18,
                runSpacing: 18,
                children: [
                  for (final color in colors)
                    InkWell(
                      onTap: () => Navigator.pop(sheetContext, color),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: color == _color
                                ? const Color(0xFF2F80ED)
                                : Colors.black26,
                            width: color == _color ? 3 : 1,
                          ),
                        ),
                      ),
                    ),
                  IconButton(
                    tooltip: 'Custom color',
                    onPressed: () async {
                      final hue = await showDialog<double>(
                        context: sheetContext,
                        builder: (dialogContext) => _HueDialog(
                          initialHue: HSVColor.fromColor(_color).hue,
                        ),
                      );
                      if (hue != null && sheetContext.mounted) {
                        Navigator.pop(
                          sheetContext,
                          HSVColor.fromAHSV(1, hue, .85, .95).toColor(),
                        );
                      }
                    },
                    icon: const Icon(Icons.color_lens_outlined),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && mounted) setState(() => _color = selected);
  }

  Future<void> _undo(BuildContext context) async {
    final undone = await PdfEditingController.undo(widget.item.path);
    if (!context.mounted) return;
    if (undone) {
      widget.onChanged();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Last PDF change undone.')));
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Nothing to undo yet.')));
    }
  }
}

class _HueDialog extends StatefulWidget {
  const _HueDialog({required this.initialHue});
  final double initialHue;

  @override
  State<_HueDialog> createState() => _HueDialogState();
}

class _HueDialogState extends State<_HueDialog> {
  late double _hue = widget.initialHue;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Custom color'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 32,
          decoration: BoxDecoration(
            color: HSVColor.fromAHSV(1, _hue, .85, .95).toColor(),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        Slider(
          value: _hue,
          min: 0,
          max: 360,
          onChanged: (value) => setState(() => _hue = value),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _hue),
        child: const Text('Use color'),
      ),
    ],
  );
}
