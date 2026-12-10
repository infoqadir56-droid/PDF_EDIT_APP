import 'package:material_ui/material_ui.dart';

enum PdfExportFormat { doc, docx, xls, xlsx, pptx, jpg, png, rtf }

class PdfConvertScreen extends StatefulWidget {
  const PdfConvertScreen({super.key, required this.onConvert});
  final Future<String?> Function(PdfExportFormat format) onConvert;
  static Future<void> show(BuildContext context, {required Future<String?> Function(PdfExportFormat format) onConvert}) => showModalBottomSheet<void>(
    context: context, isScrollControlled: true, useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => PdfConvertScreen(onConvert: onConvert),
  );
  @override
  State<PdfConvertScreen> createState() => _PdfConvertScreenState();
}

class _PdfConvertScreenState extends State<PdfConvertScreen> {
  PdfExportFormat selected = PdfExportFormat.doc;
  bool working = false;
  String? result;
  static const formats = <(PdfExportFormat, String)>[
    (PdfExportFormat.doc, 'Microsoft Word (*.doc)'), (PdfExportFormat.docx, 'Microsoft Word (*.docx)'),
    (PdfExportFormat.xls, 'Microsoft Excel (*.xls)'), (PdfExportFormat.xlsx, 'Microsoft Excel (*.xlsx)'),
    (PdfExportFormat.pptx, 'Microsoft PowerPoint (*.pptx)'), (PdfExportFormat.jpg, 'JPG (*.jpeg)'),
    (PdfExportFormat.png, 'PNG (*.png)'), (PdfExportFormat.rtf, 'Rich Text Format (*.rtf)'),
  ];
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(height: 48, child: Stack(alignment: Alignment.center, children: [
          Text('Convert to...', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: working ? null : () => Navigator.pop(context), child: const Text('Cancel'))),
        ])),
        Flexible(child: SingleChildScrollView(child: Container(
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, border: Border.all(color: Theme.of(context).colorScheme.outlineVariant), borderRadius: BorderRadius.circular(13)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < formats.length; i++) InkWell(
              onTap: working ? null : () => setState(() => selected = formats[i].$1),
              child: Container(height: 52, padding: const EdgeInsets.symmetric(horizontal: 14), decoration: i == formats.length - 1 ? null : BoxDecoration(border: Border(bottom: BorderSide(color: Theme.of(context).colorScheme.outlineVariant))), child: Row(children: [Expanded(child: Text(formats[i].$2, style: Theme.of(context).textTheme.bodyLarge)), if (selected == formats[i].$1) Icon(Icons.check, color: Theme.of(context).colorScheme.primary)])),
            ),
          ]),
        ))),
        if (result != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(result!, textAlign: TextAlign.center)),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, height: 50, child: FilledButton(onPressed: working ? null : _convert, style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))), child: working ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Convert', style: TextStyle(fontWeight: FontWeight.w700)))),
      ]),
    ),
  );
  Future<void> _convert() async {
    setState(() { working = true; result = null; });
    try { final message = await widget.onConvert(selected); if (mounted) { setState(() => result = message ?? 'Conversion cancelled.'); if (message != null) Navigator.pop(context); } }
    catch (error) { if (mounted) setState(() => result = 'Could not convert this PDF: $error'); }
    finally { if (mounted) setState(() => working = false); }
  }
}
