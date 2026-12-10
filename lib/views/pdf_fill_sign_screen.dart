import 'dart:io';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../controllers/pdf_editing_controller.dart';
import '../models/library_item.dart';
import 'pdf_edit_actions.dart';
import 'pdf_editor_screen.dart';

class PdfFillSignScreen extends StatefulWidget {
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
  State<PdfFillSignScreen> createState() => _PdfFillSignScreenState();
}

class _PdfFillSignScreenState extends State<PdfFillSignScreen> {
  String? _workingPath;
  @override
  void initState() {
    super.initState();
    _createWorkingCopy();
  }

  Future<void> _createWorkingCopy() async {
    final path = '${widget.item.path}.fillsign-${DateTime.now().microsecondsSinceEpoch}.pdf';
    await File(widget.item.path).copy(path);
    if (mounted) setState(() => _workingPath = path);
  }

  Future<void> _commit() async {
    final working = _workingPath;
    if (working == null) return;
    await File(working).copy(widget.item.path);
    await File(working).delete();
    _workingPath = null;
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Changes saved to the PDF.')));
  }

  @override
  Widget build(BuildContext context) {
    final path = _workingPath;
    if (path == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final sessionItem = LibraryItem(id: widget.item.id, name: widget.item.name, path: path, kind: widget.item.kind, addedAt: widget.item.addedAt, isFavorite: widget.item.isFavorite, isRecent: widget.item.isRecent);
    return PdfEditorScreen(
      item: sessionItem,
      mode: PdfEditorMode.fillSign,
      onModeSelected: widget.onModeSelected,
      onMore: widget.onMore,
      onDone: _commit,
      toolbarBuilder: (_, page, onChanged, onGesture, onSelection, _, _) => _FillSignToolbar(
        item: sessionItem,
        page: page,
        onChanged: onChanged,
        onGesture: onGesture,
        onSelection: onSelection,
      ),
    );
  }
}

class _FillSignToolbar extends StatefulWidget {
  const _FillSignToolbar({
    required this.item,
    required this.page,
    required this.onChanged,
    required this.onGesture,
    required this.onSelection,
  });
  final LibraryItem item;
  final int page;
  final VoidCallback onChanged;
  final ValueChanged<PdfCanvasGestureHandler?> onGesture;
  final ValueChanged<PdfCanvasSelection?> onSelection;

  @override
  State<_FillSignToolbar> createState() => _FillSignToolbarState();
}

class _FillSignToolbarState extends State<_FillSignToolbar> {
  String? _pendingSignature;
  String? _placement;
  EditablePdfObject? _selected;
  final Map<String, Color> _stampColors = {
    'APPROVED': const Color(0xFF52CD68), 'NOT APPROVED': const Color(0xFFE4434B),
    '✓': const Color(0xFF52CD68), '✕': const Color(0xFFE4434B),
    'COMPLETED': const Color(0xFF52CD68), 'REJECTED': const Color(0xFFE4434B),
    'CONFIRMED': const Color(0xFF9D4CEC), 'CONFIDENTIAL': const Color(0xFFFFA500),
  };
  LibraryItem get item => widget.item;
  int get page => widget.page;
  VoidCallback get onChanged => widget.onChanged;
  bool _selectHandlerInstalled = false;

  @override
  Widget build(BuildContext context) {
    if (!_selectHandlerInstalled) {
      _selectHandlerInstalled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onGesture(_handlePageGesture);
      });
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [Container(
    height: 54,
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _tool(context, Icons.text_fields_rounded, 'Add text', 'text'),
          _tool(context, Icons.check_rounded, 'Check mark', '✓'),
          _tool(context, Icons.close_rounded, 'Cross mark', '✕'),
          _tool(context, Icons.approval_outlined, 'Stamp', 'stamp'),
          _tool(context, Icons.draw_rounded, 'Signature', 'signature'),
          IconButton(
            onPressed: () => _undo(context),
            icon: const Icon(Icons.undo_rounded),
          ),
        ],
      ),
    ),
  ),
  if (_placement != null) Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Text('Tap where you want to add ${_placement == '✓' ? 'the checkmark' : _placement == '✕' ? 'the cross' : _placement == 'text' ? 'the text' : _placement == 'signature' ? 'the signature' : _placement!.replaceFirst('stamp:', '')}', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 13))),
  if (_selected != null) SizedBox(height: 38, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [if (_selected!.type == 'text') TextButton.icon(onPressed: () => _editText(), icon: const Icon(Icons.edit_outlined,size:18), label: const Text('Edit')), TextButton.icon(onPressed: () => _deleteSelected(), icon: const Icon(Icons.delete_outline,size:18), label: const Text('Delete'))])),
  ]);
  }

  Widget _tool(BuildContext context, IconData icon, String label, String tool) => IconButton(
    tooltip: label,
    onPressed: () => _activate(context, label, tool),
    icon: Icon(
      icon,
      size: 23,
      color: _placement == tool ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
    ),
    style: IconButton.styleFrom(backgroundColor: _placement == tool ? Theme.of(context).colorScheme.primaryContainer : null, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9))),
  );

  Future<void> _activate(BuildContext context, String label, String tool) async {
    if (tool == 'stamp') {
      final stamp = await _chooseStamp(context);
      if (stamp == null || !context.mounted) return;
      _setPlacement('stamp:$stamp');
      return;
    }
    if (tool == 'text' || tool == '✓' || tool == '✕') {
      _setPlacement(tool);
      return;
    }
    switch (label) {
      case 'Signature':
        final prefs = await SharedPreferences.getInstance();
        if (!context.mounted) return;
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
          setState(() => _placement = 'signature');
          widget.onGesture(_placeSignature);
        }
    }
  }

  void _setPlacement(String type) {
    setState(() { _placement = type; _selected = null; });
    widget.onSelection(null);
    widget.onGesture(_handlePageGesture);
  }

  Future<String?> _chooseStamp(BuildContext context) => showModalBottomSheet<String>(
    context: context, isScrollControlled: true, useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (sheetContext) => StatefulBuilder(builder: (context, refresh) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 14), child: Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(height: 46, child: Stack(alignment: Alignment.center, children: [const Text('Stamp', style: TextStyle(fontSize: 17,fontWeight: FontWeight.w600)), Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => Navigator.pop(sheetContext), child: const Text('Cancel')))])),
      ListTile(contentPadding: EdgeInsets.zero, title: const Text('Create stamp'), trailing: const Icon(Icons.add), onTap: () async { final s = await _createStamp(context); if (s != null && sheetContext.mounted) Navigator.pop(sheetContext, s); }),
      Divider(color: Theme.of(context).colorScheme.outlineVariant),
      Flexible(child: GridView.count(shrinkWrap: true, crossAxisCount: 2, mainAxisSpacing: 20, crossAxisSpacing: 16, childAspectRatio: 2.35, children: [for (final stamp in _stampColors.keys) _stampTile(context, stamp, () => Navigator.pop(sheetContext, stamp))])),
    ])))));

  Widget _stampTile(BuildContext context, String stamp, VoidCallback choose) {
    final color = _stampColors[stamp]!;
    final icon = stamp == '✓' || stamp == '✕';
    final outlined = stamp == 'COMPLETED' || stamp == 'REJECTED';
    return InkWell(onTap: choose, borderRadius: BorderRadius.circular(8), child: Container(alignment: Alignment.center, padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: outlined || icon ? Colors.transparent : color, border: outlined ? Border.all(color: color, width: 2) : null, borderRadius: BorderRadius.circular(8)), child: icon ? Icon(stamp == '✓' ? Icons.check_rounded : Icons.close_rounded, color: color, size: 32) : Text(stamp, textAlign: TextAlign.center, style: TextStyle(color: outlined ? color : Colors.white, fontWeight: FontWeight.w700, fontSize: 12))));
  }

  Future<String?> _createStamp(BuildContext context) async {
    final controller = TextEditingController();
    var color = const Color(0xFF52CD68); var outlined = false;
    return showDialog<String>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(title: const Text('Create stamp'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: controller, maxLength: 20, decoration: const InputDecoration(labelText: 'Text'), onChanged: (_) => setDialog(() {})), Wrap(spacing: 8, children: [for (final c in [const Color(0xFF52CD68),const Color(0xFFE4434B),const Color(0xFF9D4CEC),const Color(0xFFFFA500),Colors.blue,Colors.black]) IconButton(onPressed: () => setDialog(() => color = c), icon: Icon(Icons.circle, color: c))]), SwitchListTile(title: const Text('Outlined'), value: outlined, onChanged: (v) => setDialog(() => outlined = v)), Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: outlined ? Colors.transparent : color, border: outlined ? Border.all(color: color, width: 2) : null, borderRadius: BorderRadius.circular(8)), child: Text(controller.text.isEmpty ? 'PREVIEW' : controller.text.toUpperCase(), style: TextStyle(color: outlined ? color : Colors.white,fontWeight: FontWeight.bold)))]), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), TextButton(onPressed: controller.text.trim().isEmpty ? null : () => Navigator.pop(ctx, controller.text.trim().toUpperCase()), child: const Text('Save'))])));
  }

  Future<void> _handlePageGesture(List<Offset> points, Size rendered, int pageNumber) async {
    if (points.isEmpty) return;
    final pageContext = context;
    final size = await PdfEditingController.pageSize(item.path, pageNumber);
    if (!pageContext.mounted) return;
    final sx = size.width / rendered.width, sy = size.height / rendered.height;
    final mapped = points.map((p) => Offset(p.dx*sx,p.dy*sy)).toList();
    if (_placement != null) {
      final point = mapped.last;
      final mode = _placement!;
      final id = 'fill-${DateTime.now().microsecondsSinceEpoch}';
      if (mode == 'text') {
        if (!pageContext.mounted) return;
        final text = await askForText(pageContext, title: 'Add text', hint: 'Enter text');
        if (text == null || text.trim().isEmpty || !pageContext.mounted) {
          _clearPlacement();
          return;
        }
        await PdfEditingController.addTextAt(item.path, pageNumber, text.trim(), id, Offset(point.dx - 40, point.dy - 12));
      } else {
        await PdfEditingController.addFillSignObject(item.path, pageNumber, id, mode, point);
      }
      onChanged();
      await _selectObject(pageNumber, id);
      _clearPlacement();
      return;
    }
    final objects = await PdfEditingController.editableObjects(item.path, pageNumber);
    if (points.length == 1) {
      final hit = objects.reversed.where((o) => o.type == 'fillsign' || o.type == 'text' || o.type == 'image').cast<EditablePdfObject?>().firstWhere((o) => o!.bounds.inflate(5).contains(mapped.last), orElse: () => null);
      if (hit != null) {
        await _selectObject(pageNumber, hit.id);
      } else {
        setState(() => _selected = null);
        widget.onSelection(null);
      }
      return;
    }
    final selected = _selected;
    if (selected == null || _selectedPage != pageNumber) return;
    final delta = mapped.last - mapped.first;
    final start = mapped.first;
    final threshold = 20 * sx;
    final b = selected.bounds;
    final handles = <Offset>[b.topLeft, Offset(b.center.dx,b.top), b.topRight,
      Offset(b.right,b.center.dy), b.bottomRight, Offset(b.center.dx,b.bottom),
      b.bottomLeft, Offset(b.left,b.center.dy)];
    var nearest = -1; var distance = double.infinity;
    for (var i=0;i<handles.length;i++) { final d=(start-handles[i]).distance; if(d<distance){distance=d;nearest=i;} }
    Rect next;
    if (distance < threshold) {
      var left=b.left, top=b.top, right=b.right, bottom=b.bottom;
      if (nearest==0 || nearest==6 || nearest==7) left += delta.dx;
      if (nearest==2 || nearest==3 || nearest==4) right += delta.dx;
      if (nearest==0 || nearest==1 || nearest==2) top += delta.dy;
      if (nearest==4 || nearest==5 || nearest==6) bottom += delta.dy;
      if (right-left < 18) {
        if (nearest==0||nearest==6||nearest==7) {
          left=right-18;
        } else {
          right=left+18;
        }
      }
      if (bottom-top < 18) {
        if (nearest==0||nearest==1||nearest==2) {
          top=bottom-18;
        } else {
          bottom=top+18;
        }
      }
      next = Rect.fromLTRB(left,top,right,bottom);
    } else {
      next = selected.bounds.shift(delta);
    }
    next = Rect.fromLTWH(
      next.left.clamp(0.0, size.width - next.width).toDouble(),
      next.top.clamp(0.0, size.height - next.height).toDouble(),
      next.width.clamp(18.0, size.width).toDouble(),
      next.height.clamp(18.0, size.height).toDouble(),
    );
    await PdfEditingController.updateEditableObject(item.path,pageNumber,selected.id,next);
    onChanged(); await _selectObject(pageNumber,selected.id);
  }

  int? _selectedPage;
  Future<void> _selectObject(int pageNumber, String id) async {
    final objects = await PdfEditingController.editableObjects(item.path,pageNumber);
    EditablePdfObject? hit;
    for (final object in objects) { if (object.id == id) { hit = object; break; } }
    if (!mounted) return;
    setState(() { _selected = hit; _selectedPage = hit == null ? null : pageNumber; });
    widget.onSelection(hit == null ? null : (bounds: hit.bounds, page: pageNumber, pageSize: hit.pageSize));
  }
  void _clearPlacement() { if (mounted) setState(() => _placement = null); widget.onGesture(_handlePageGesture); }
  Future<void> _deleteSelected() async { final s=_selected; final p=_selectedPage; if(s==null||p==null)return; await PdfEditingController.deleteEditableObject(item.path,p,s.id); onChanged(); setState(()=>_selected=null); widget.onSelection(null); }
  Future<void> _editText() async { final s=_selected; final p=_selectedPage; if(s==null||p==null)return; final text=await askForText(context,title:'Edit text',hint:s.text); if(text==null)return; await PdfEditingController.updateEditableObject(item.path,p,s.id,s.bounds,text:text); onChanged(); await _selectObject(p,s.id); }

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
    await PdfEditingController.addImageAt(
        item.path,
        pageNumber,
        path,
        id,
        Offset(
          p.dx * size.width / rendered.width - w / 2,
          p.dy * size.height / rendered.height - h / 2,
        ),
      );
    onChanged();
    await _selectObject(pageNumber, id);
    _pendingSignature = null;
    if (mounted) setState(() => _placement = null);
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
                if (!context.mounted) return;
                if (source != null) {
                  _pick(source);
                }
              }
              if (s.first == 2) {
                FocusScope.of(context).requestFocus(FocusNode());
              }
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
