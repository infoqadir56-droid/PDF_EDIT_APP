import 'package:flutter/material.dart';

import '../controllers/pdf_editing_controller.dart';
import '../models/library_item.dart';
import 'pdf_edit_actions.dart';
import 'pdf_editor_screen.dart';

class PdfAnnotateScreen extends StatelessWidget {
  const PdfAnnotateScreen({super.key, required this.item, required this.onModeSelected, required this.onMore});
  final LibraryItem item;
  final ValueChanged<PdfEditorMode> onModeSelected;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) => PdfEditorScreen(
        item: item,
        mode: PdfEditorMode.annotate,
        onModeSelected: onModeSelected,
        onMore: onMore,
        toolbarBuilder: (_, page, onChanged) => _AnnotateToolbar(item: item, page: page, onChanged: onChanged),
      );
}

class _AnnotateToolbar extends StatefulWidget {
  const _AnnotateToolbar({required this.item, required this.page, required this.onChanged});
  final LibraryItem item;
  final int page;
  final VoidCallback onChanged;

  @override
  State<_AnnotateToolbar> createState() => _AnnotateToolbarState();
}

class _AnnotateToolbarState extends State<_AnnotateToolbar> {
  int _selected = 0;
  static const _tools = [
    (Icons.highlight_rounded, 'Highlight', Color(0xFFFFEA00)),
    (Icons.format_underline_rounded, 'Underline', Color(0xFFB7F1A8)),
    (Icons.format_strikethrough_rounded, 'Strikethrough', Color(0xFFFF9E9E)),
    (Icons.edit_outlined, 'Pen', null),
    (Icons.draw_outlined, 'Pencil', null),
    (Icons.cleaning_services_outlined, 'Eraser', null),
    (Icons.chat_bubble_outline_rounded, 'Comment', null),
    (Icons.text_fields_rounded, 'Add Text', null),
  ];

  @override
  Widget build(BuildContext context) => Container(
        height: 54,
        color: const Color(0xFFF6F6F6),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (var i = 0; i < _tools.length; i++) _tool(context, i),
            IconButton(tooltip: 'Undo', onPressed: () => _undo(context), icon: const Icon(Icons.undo_rounded, color: Colors.black54)),
          ]),
        ),
      );

  Widget _tool(BuildContext context, int index) {
    final (icon, label, color) = _tools[index];
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: () async {
          setState(() => _selected = index);
          switch (label) {
            case 'Highlight' || 'Underline' || 'Strikethrough':
              await runPdfEdit(context, () => PdfEditingController.addMarkup(widget.item.path, widget.page, label), widget.onChanged);
            case 'Pen' || 'Pencil':
              final points = await askForStroke(context);
              if (points != null && context.mounted) {
                await runPdfEdit(context, () => PdfEditingController.drawStroke(widget.item.path, widget.page, points, pencil: label == 'Pencil'), widget.onChanged);
              }
            case 'Eraser':
              await runPdfEdit(context, () => PdfEditingController.whiteout(widget.item.path, widget.page), widget.onChanged);
            case 'Comment':
              final text = await askForText(context, title: 'Add a comment');
              if (text != null && context.mounted) {
                await runPdfEdit(context, () => PdfEditingController.addComment(widget.item.path, widget.page, text), widget.onChanged);
              }
            case 'Add Text':
              await addTextToPdf(context, widget.item.path, widget.page, widget.onChanged);
          }
        },
        child: Container(
          width: 45,
          height: 40,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: _selected == index ? (color ?? const Color(0xFFE8F1FF)) : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, size: 22, color: const Color(0xFF555B66)),
        ),
      ),
    );
  }

  Future<void> _undo(BuildContext context) async {
    final undone = await PdfEditingController.undo(widget.item.path);
    if (!context.mounted) return;
    if (undone) {
      widget.onChanged();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Last PDF change undone.')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nothing to undo yet.')));
    }
  }
}
