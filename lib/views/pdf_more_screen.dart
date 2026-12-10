import 'package:material_ui/material_ui.dart';
import '../models/library_item.dart';

class PdfMoreScreen {
  static Future<void> show(BuildContext context, LibraryItem item, int currentPage, {
    required Future<void> Function() onViewSettings,
    required Future<void> Function() onGoToPage,
    required Future<void> Function() onConvert,
    required Future<void> Function() onShare,
    required Future<void> Function() onPrint,
    required Future<void> Function() onSaveAs,
    required Future<void> Function() onOcr,
  }) => showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss viewer menu',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (context, animation, secondaryAnimation) => _PdfMoreMenu(
      item: item,
      currentPage: currentPage,
      actions: [onViewSettings, onGoToPage, onConvert, onShare, onPrint, onSaveAs, onOcr],
    ),
    transitionBuilder: (context, animation, secondaryAnimation, child) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(alignment: Alignment.topRight, scale: Tween<double>(begin: .96, end: 1).animate(animation), child: child),
    ),
  );
}

class _PdfMoreMenu extends StatelessWidget {
  const _PdfMoreMenu({required this.item, required this.currentPage, required this.actions});
  final LibraryItem item;
  final int currentPage;
  final List<Future<void> Function()> actions;
  static const entries = <(IconData, String)>[
    (Icons.visibility_outlined, 'View Settings'), (Icons.input_rounded, 'Go to Page'),
    (Icons.picture_as_pdf_outlined, 'Convert'), (Icons.share_outlined, 'Share'),
    (Icons.print_outlined, 'Print'), (Icons.save_alt_rounded, 'Save as'),
    (Icons.document_scanner_outlined, 'OCR'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(children: [
      Positioned.fill(child: GestureDetector(onTap: () => Navigator.pop(context))),
      SafeArea(child: Align(alignment: Alignment.topRight, child: Container(
            width: (MediaQuery.sizeOf(context).width * .72)
                .clamp(250.0, 320.0)
                .toDouble(),
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height - 82),
        margin: const EdgeInsets.only(top: 48, right: 8),
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        decoration: BoxDecoration(color: theme.colorScheme.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: theme.colorScheme.outlineVariant), boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 18, offset: Offset(0, 6))]),
        child: Material(color: Colors.transparent, child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(padding: const EdgeInsets.fromLTRB(8, 4, 8, 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Modified ${item.addedAt.toLocal().toString().substring(0, 16)}', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ])),
          Flexible(child: SingleChildScrollView(child: DecoratedBox(
            decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerLow, borderRadius: BorderRadius.circular(12), border: Border.all(color: theme.colorScheme.outlineVariant)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [for (var i = 0; i < entries.length; i++) _action(context, i)]),
          ))),
        ])),
      ))),
    ]);
  }

  Widget _action(BuildContext context, int index) {
    final (icon, title) = entries[index];
    final theme = Theme.of(context);
    return InkWell(
      onTap: () { Navigator.pop(context); actions[index](); },
      child: Container(height: 52, padding: const EdgeInsets.symmetric(horizontal: 10), decoration: index == entries.length - 1 ? null : BoxDecoration(border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant))), child: Row(children: [
        Expanded(child: Text(title, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500))),
        Icon(icon, color: theme.colorScheme.onSurfaceVariant, size: 23),
      ])),
    );
  }
}
