import 'package:flutter/material.dart';

import '../controllers/pdf_editing_controller.dart';
import '../models/library_item.dart';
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
    toolbarBuilder: (_, page, onChanged, onGestureHandlerChanged) =>
        _AnnotateToolbar(
          item: item,
          page: page,
          onChanged: onChanged,
          onGestureHandlerChanged: onGestureHandlerChanged,
        ),
  );
}

class _AnnotateToolbar extends StatefulWidget {
  const _AnnotateToolbar({
    required this.item,
    required this.page,
    required this.onChanged,
    required this.onGestureHandlerChanged,
  });
  final LibraryItem item;
  final int page;
  final VoidCallback onChanged;
  final ValueChanged<PdfCanvasGestureHandler?> onGestureHandlerChanged;

  @override
  State<_AnnotateToolbar> createState() => _AnnotateToolbarState();
}

class _AnnotateToolbarState extends State<_AnnotateToolbar> {
  String? _selected;
  Color _color = const Color(0xFFFFEB00);

  static const _tools = <(IconData, String)>[
    (Icons.highlight_rounded, 'Highlight'),
    (Icons.format_underline_rounded, 'Underline'),
    (Icons.format_strikethrough_rounded, 'Strikethrough'),
    (Icons.edit_outlined, 'Pen'),
    (Icons.draw_outlined, 'Pencil'),
    (Icons.cleaning_services_outlined, 'Eraser'),
    (Icons.chat_bubble_outline_rounded, 'Comment'),
    (Icons.crop_square_rounded, 'Shape'),
    (Icons.text_fields_rounded, 'Add Text'),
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
          for (final (icon, label) in _tools) _tool(icon, label, dark),
          _colorButton(dark),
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
    return Tooltip(
      message: label,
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
                color: dark ? Colors.white70 : const Color(0xFF60656D),
              ),
              if (selected)
                Positioned(
                  right: 5,
                  top: 10,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: _color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: dark ? Colors.white : Colors.white,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _colorButton(bool dark) => InkWell(
    onTap: () => _chooseColor(),
    child: SizedBox(
      width: 43,
      child: Center(
        child: Container(
          width: 23,
          height: 23,
          decoration: BoxDecoration(
            color: _color,
            shape: BoxShape.circle,
            border: Border.all(
              color: dark ? Colors.white70 : Colors.black26,
              width: 1,
            ),
          ),
        ),
      ),
    ),
  );

  void _selectTool(String tool) {
    setState(() => _selected = tool);
    widget.onGestureHandlerChanged(
      (points, size) => _applyGesture(tool, points, size),
    );
  }

  Future<void> _applyGesture(
    String tool,
    List<Offset> points,
    Size size,
  ) async {
    if (!mounted) return;
    String? text;
    if (tool == 'Add Text' || tool == 'Comment') {
      text = await askForText(
        context,
        title: tool == 'Comment' ? 'Add a note' : 'Add text',
        hint: tool == 'Comment'
            ? 'Write your note'
            : 'Enter text to place on the page',
      );
      if (text == null || !mounted) return;
    }
    await runPdfEdit(
      context,
      () => PdfEditingController.applyAnnotationGesture(
        widget.item.path,
        widget.page,
        tool,
        points,
        size,
        _color,
        text: text,
      ),
      widget.onChanged,
    );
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
