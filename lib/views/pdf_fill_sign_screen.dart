import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
    toolbarBuilder: (_, page, onChanged, onGesture, _, _, _) =>
        _FillSignToolbar(
          item: item,
          page: page,
          onChanged: onChanged,
          onGesture: onGesture,
        ),
  );
}

class _FillSignToolbar extends StatefulWidget {
  const _FillSignToolbar({
    required this.item,
    required this.page,
    required this.onChanged,
    required this.onGesture,
  });
  final LibraryItem item;
  final int page;
  final VoidCallback onChanged;
  final ValueChanged<PdfCanvasGestureHandler?> onGesture;

  @override
  State<_FillSignToolbar> createState() => _FillSignToolbarState();
}

class _FillSignToolbarState extends State<_FillSignToolbar> {
  String? _pendingSignature;
  LibraryItem get item => widget.item;
  int get page => widget.page;
  VoidCallback get onChanged => widget.onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 54,
    color: Theme.of(context).colorScheme.surfaceContainerLow,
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
            icon: const Icon(Icons.undo_rounded),
          ),
        ],
      ),
    ),
  );

  Widget _tool(BuildContext context, IconData icon, String label) => IconButton(
    tooltip: label,
    onPressed: () => _activate(context, label),
    icon: Icon(
      icon,
      size: 23,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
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
        final prefs = await SharedPreferences.getInstance();
        var saved = prefs.getStringList('saved.signatures') ?? <String>[];
        final choice = await showModalBottomSheet<String>(
          context: context,
          showDragHandle: true,
          builder: (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: const Text('Signature'),
                  leading: TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.add),
                  title: const Text('Create Signature'),
                  onTap: () async {
                    final result = await Navigator.of(ctx)
                        .push<({String path, bool save})>(
                          MaterialPageRoute(
                            builder: (_) => const _SignatureCreator(),
                          ),
                        );
                    if (result != null) {
                      if (result.save) {
                        saved = [...saved, result.path];
                        await prefs.setStringList('saved.signatures', saved);
                      }
                      if (ctx.mounted) Navigator.pop(ctx, result.path);
                    }
                  },
                ),
                for (final path in saved)
                  ListTile(
                    title: Image.file(
                      File(path),
                      height: 46,
                      alignment: Alignment.centerLeft,
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.remove),
                      onPressed: () async {
                        saved.remove(path);
                        await prefs.setStringList('saved.signatures', saved);
                        if (ctx.mounted) (ctx as Element).markNeedsBuild();
                      },
                    ),
                    onTap: () => Navigator.pop(ctx, path),
                  ),
              ],
            ),
          ),
        );
        if (choice != null && context.mounted) {
          _pendingSignature = choice;
          widget.onGesture(_placeSignature);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Tap the page where you want to add the signature.',
              ),
            ),
          );
        }
    }
  }

  Future<void> _placeSignature(
    List<Offset> points,
    Size rendered,
    int pageNumber,
  ) async {
    final path = _pendingSignature;
    if (path == null || points.isEmpty) return;
    final size = await PdfEditingController.pageSize(item.path, pageNumber);
    final p = points.last;
    final codec = await ui.instantiateImageCodec(
      await File(path).readAsBytes(),
    );
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final scale = (size.width * .34) / image.width;
    final w = image.width * scale, h = image.height * scale;
    image.dispose();
    codec.dispose();
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    await runPdfEdit(
      context,
      () => PdfEditingController.addImageAt(
        item.path,
        pageNumber,
        path,
        id,
        Offset(
          p.dx * size.width / rendered.width - w / 2,
          p.dy * size.height / rendered.height - h / 2,
        ),
      ),
      onChanged,
    );
    _pendingSignature = null;
    widget.onGesture(null);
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

class _SignatureCreator extends StatefulWidget {
  const _SignatureCreator();
  @override
  State<_SignatureCreator> createState() => _SignatureCreatorState();
}

class _SignatureCreatorState extends State<_SignatureCreator> {
  final _key = GlobalKey();
  final _points = <Offset>[];
  final _text = TextEditingController();
  int _tab = 0;
  Color _color = Colors.black;
  bool _save = true;
  String? _imagePath;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final boundary =
        _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final file = File(
      '${dir.path}${Platform.pathSeparator}signature-${DateTime.now().microsecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(data.buffer.asUint8List());
    if (mounted) Navigator.pop(context, (path: file.path, save: _save));
  }

  Future<void> _pick(ImageSource source) async {
    final f = await ImagePicker().pickImage(source: source);
    if (f != null && mounted) setState(() => _imagePath = f.path);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      actions: [
        FilledButton(
          onPressed:
              (_points.isEmpty && _text.text.isEmpty && _imagePath == null)
              ? null
              : _finish,
          child: const Text('Done'),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Draw')),
              ButtonSegment(value: 1, label: Text('Image')),
              ButtonSegment(value: 2, label: Text('Type')),
            ],
            selected: {_tab},
            onSelectionChanged: (s) async {
              setState(() => _tab = s.first);
              if (s.first == 1) {
                final source = await showMenu<ImageSource>(
                  context: context,
                  position: const RelativeRect.fromLTRB(120, 100, 20, 0),
                  items: const [
                    PopupMenuItem(
                      value: ImageSource.gallery,
                      child: Text('Photo Library'),
                    ),
                    PopupMenuItem(
                      value: ImageSource.camera,
                      child: Text('Take Photo'),
                    ),
                  ],
                );
                if (source != null) _pick(source);
              }
              if (s.first == 2)
                FocusScope.of(context).requestFocus(FocusNode());
            },
          ),
          SwitchListTile(
            title: const Text('Save to Device'),
            value: _save,
            onChanged: (v) => setState(() => _save = v),
            secondary: TextButton(
              onPressed: () => setState(() => _points.clear()),
              child: const Text('Clear'),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final c in [Colors.blue, Colors.deepPurple, Colors.black])
                IconButton(
                  onPressed: () => setState(() => _color = c),
                  icon: Icon(Icons.circle, color: c),
                  isSelected: _color == c,
                ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(40, 8, 40, 24),
              child: RepaintBoundary(
                key: _key,
                child: GestureDetector(
                  onPanStart: _tab == 0
                      ? (d) => setState(() => _points.add(d.localPosition))
                      : null,
                  onPanUpdate: _tab == 0
                      ? (d) => setState(() => _points.add(d.localPosition))
                      : null,
                  child: Container(
                    color: Colors.white,
                    width: double.infinity,
                    child: _tab == 2
                        ? Center(
                            child: TextField(
                              controller: _text,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 42, color: _color),
                              decoration: const InputDecoration(
                                hintText: 'Type your name',
                                filled: false,
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          )
                        : _tab == 1 && _imagePath != null
                        ? Image.file(File(_imagePath!), fit: BoxFit.contain)
                        : CustomPaint(
                            painter: _SignaturePainter(_points, _color),
                            child: const SizedBox.expand(),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SignaturePainter extends CustomPainter {
  const _SignaturePainter(this.points, this.color);
  final List<Offset> points;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final p = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length - 1; i++) {
      final mid = (points[i] + points[i + 1]) / 2;
      path.quadraticBezierTo(points[i].dx, points[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter old) =>
      old.points != points || old.color != color;
}
