import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/pdf_editing_controller.dart';

Future<String?> askForText(BuildContext context, {required String title, String hint = 'Enter text'}) async {
  final controller = TextEditingController();
  final value = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 260,
        child: TextField(
          controller: controller,
          autofocus: true,
          maxLines: hint.contains('note') ? 3 : 1,
          textInputAction: TextInputAction.done,
          onSubmitted: (text) => Navigator.pop(dialogContext, text.trim()),
          decoration: InputDecoration(
            hintText: hint,
            isDense: true,
            border: const OutlineInputBorder(),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Add')),
      ],
    ),
  );
  controller.dispose();
  return value == null || value.isEmpty ? null : value;
}

Future<List<Offset>?> askForStroke(BuildContext context) {
  final points = <Offset>[];
  final key = GlobalKey();
  return showDialog<List<Offset>>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Draw on the page'),
        content: SizedBox(
          width: 300,
          height: 220,
          child: GestureDetector(
            key: key,
            onPanStart: (details) => setState(() => points
              ..clear()
              ..add(_normalizedPoint(key, details.localPosition))),
            onPanUpdate: (details) => setState(() => points.add(_normalizedPoint(key, details.localPosition))),
            child: CustomPaint(
              painter: _StrokePainter(points),
              child: Container(
                decoration: BoxDecoration(border: Border.all(color: const Color(0xFFB8C1CC)), borderRadius: BorderRadius.circular(10)),
                alignment: Alignment.center,
                child: points.isEmpty ? const Text('Use your finger to draw here', style: TextStyle(color: Colors.black54)) : null,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => setState(points.clear), child: const Text('Clear')),
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: points.length < 2 ? null : () => Navigator.pop(dialogContext, List.of(points)), child: const Text('Apply')),
        ],
      ),
    ),
  );
}

Offset _normalizedPoint(GlobalKey key, Offset point) {
  final box = key.currentContext!.findRenderObject()! as RenderBox;
  return Offset(
    (point.dx / box.size.width).clamp(0.0, 1.0),
    (point.dy / box.size.height).clamp(0.0, 1.0),
  );
}

class _StrokePainter extends CustomPainter {
  const _StrokePainter(this.points);
  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final paint = Paint()
      ..color = const Color(0xFF235DAF)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(points.first.dx * size.width, points.first.dy * size.height);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx * size.width, point.dy * size.height);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _StrokePainter oldDelegate) => true;
}

Future<void> runPdfEdit(BuildContext context, Future<void> Function() action, VoidCallback onChanged) async {
  try {
    await action();
    onChanged();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Change saved to the PDF.'), behavior: SnackBarBehavior.floating),
      );
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update PDF: $error'), behavior: SnackBarBehavior.floating),
      );
    }
  }
}

Future<void> addTextToPdf(BuildContext context, String path, int page, VoidCallback onChanged) async {
  final text = await askForText(context, title: 'Add text to page $page');
  if (text == null || !context.mounted) return;
  await runPdfEdit(context, () => PdfEditingController.addText(path, page, text), onChanged);
}

Future<void> addImageToPdf(BuildContext context, String path, int page, VoidCallback onChanged) async {
  try {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result == null || result.files.single.path == null || !context.mounted) return;
    await runPdfEdit(
      context,
      () => PdfEditingController.addImage(path, page, result.files.single.path!),
      onChanged,
    );
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not add image: $error')));
    }
  }
}
