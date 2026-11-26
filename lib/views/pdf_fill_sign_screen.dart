import 'package:flutter/material.dart';
import '../controllers/pdf_editing_controller.dart';
import '../models/library_item.dart';
import 'pdf_edit_actions.dart';
import 'pdf_editor_screen.dart';

class PdfFillSignScreen extends StatelessWidget {
  const PdfFillSignScreen({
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
    mode: PdfEditorMode.fillSign,
    onModeSelected: onModeSelected,
    onMore: onMore,
    toolbarBuilder: (_, page, onChanged, _, _, _, _) =>
        _FillSignToolbar(item: item, page: page, onChanged: onChanged),
  );
}

class _FillSignToolbar extends StatelessWidget {
  const _FillSignToolbar({
    required this.item,
    required this.page,
    required this.onChanged,
  });
  final LibraryItem item;
  final int page;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 54,
    color: const Color(0xFFF6F6F6),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _tool(context, Icons.text_fields_rounded, 'Add text'),
          _tool(context, Icons.check_rounded, 'Check mark'),
          _tool(context, Icons.close_rounded, 'Cross mark'),
          _tool(context, Icons.approval_outlined, 'Stamp'),
          _tool(context, Icons.draw_rounded, 'Signature'),
          IconButton(
            onPressed: () => _undo(context),
            icon: const Icon(Icons.undo_rounded, color: Colors.black54),
          ),
        ],
      ),
    ),
  );

  Widget _tool(BuildContext context, IconData icon, String label) => IconButton(
    tooltip: label,
    onPressed: () => _activate(context, label),
    icon: Icon(icon, size: 23, color: Colors.black54),
  );

  Future<void> _activate(BuildContext context, String label) async {
    switch (label) {
      case 'Add text':
        await addTextToPdf(context, item.path, page, onChanged);
      case 'Check mark':
        await runPdfEdit(
          context,
          () => PdfEditingController.addMark(item.path, page, '✓'),
          onChanged,
        );
      case 'Cross mark':
        await runPdfEdit(
          context,
          () => PdfEditingController.addMark(item.path, page, '✕'),
          onChanged,
        );
      case 'Stamp':
        final stamp = await showModalBottomSheet<String>(
          context: context,
          builder: (sheetContext) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'Choose a stamp',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
                for (final value in [
                  'APPROVED',
                  'NOT APPROVED',
                  'COMPLETED',
                  'CONFIDENTIAL',
                ])
                  ListTile(
                    title: Text(value),
                    onTap: () => Navigator.pop(sheetContext, value),
                  ),
              ],
            ),
          ),
        );
        if (stamp != null && context.mounted) {
          await runPdfEdit(
            context,
            () => PdfEditingController.addStamp(item.path, page, stamp),
            onChanged,
          );
        }
      case 'Signature':
        final name = await askForText(
          context,
          title: 'Create signature',
          hint: 'Type your name',
        );
        if (name != null && context.mounted) {
          await runPdfEdit(
            context,
            () => PdfEditingController.addSignature(item.path, page, name),
            onChanged,
          );
        }
    }
  }

  Future<void> _undo(BuildContext context) async {
    final undone = await PdfEditingController.undo(item.path);
    if (!context.mounted) return;
    if (undone) {
      onChanged();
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
