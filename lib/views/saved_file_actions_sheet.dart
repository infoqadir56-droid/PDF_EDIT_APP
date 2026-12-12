import 'package:material_ui/material_ui.dart';

import '../models/library_item.dart';
import '../services/conversion_strings.dart';

Future<String?> showSavedFileActionsSheet(
  BuildContext context,
  LibraryItem item,
) {
  final strings = ConversionStrings(Localizations.localeOf(context));
  return showModalBottomSheet<String>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(strings.text('fileViewerUnavailable')),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.ios_share_rounded),
              title: Text(strings.text('shareFile')),
              onTap: () => Navigator.pop(sheetContext, 'share'),
            ),
            ListTile(
              leading: const Icon(Icons.save_alt_rounded),
              title: Text(strings.text('saveCopy')),
              onTap: () => Navigator.pop(sheetContext, 'save_copy'),
            ),
          ],
        ),
      ),
    ),
  );
}
