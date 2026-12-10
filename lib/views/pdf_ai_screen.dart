import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/library_item.dart';

class PdfAiScreen extends StatelessWidget {
  const PdfAiScreen({
    super.key,
    required this.item,
    required this.currentPage,
    required this.onChat,
    required this.onSummarize,
  });
  final LibraryItem item;
  final int currentPage;
  final VoidCallback onChat;
  final VoidCallback onSummarize;

  static Future<void> show(
    BuildContext context, {
    required LibraryItem item,
    required int currentPage,
    required VoidCallback onChat,
    required VoidCallback onSummarize,
  }) => showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => PdfAiScreen(
      item: item,
      currentPage: currentPage,
      onChat: onChat,
      onSummarize: onSummarize,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(
              Icons.auto_awesome_outlined,
              color: theme.colorScheme.primary,
            ),
            title: Text(l10n.aiChatTitle),
            subtitle: Text(l10n.aiChatEntrySubtitle),
            onTap: onChat,
          ),
          Divider(height: 1, color: theme.colorScheme.outlineVariant),
          ListTile(
            leading: Icon(
              Icons.summarize_outlined,
              color: theme.colorScheme.primary,
            ),
            title: Text(l10n.aiSummarizeEntry),
            subtitle: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: onSummarize,
          ),
        ],
      ),
    );
  }
}
