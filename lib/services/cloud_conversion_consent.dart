import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'conversion_strings.dart';

class CloudConversionConsent {
  static const _key = 'privacy.cloudConversionConsent';

  static Future<bool> request(BuildContext context) async {
    final strings = ConversionStrings(Localizations.localeOf(context));
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(_key) == true) return true;
    if (!context.mounted) return false;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(strings.text('cloudConsent')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(strings.text('cloudCancel'))),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(strings.text('cloudAgree'))),
        ],
      ),
    ) ?? false;
    if (accepted) await preferences.setBool(_key, true);
    return accepted;
  }

  static Future<void> showQualityNote(BuildContext context) async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool('cloudConversion.hideQualityNote') == true || !context.mounted) return;
    final strings = ConversionStrings(Localizations.localeOf(context));
    var hide = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          content: Text(strings.text('cloudQuality')),
          actions: [
            CheckboxListTile(
              value: hide,
              onChanged: (value) => setState(() => hide = value ?? false),
              title: Text(strings.text('cloudDontShow')),
            ),
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(strings.text('okay'))),
          ],
        ),
      ),
    );
    if (hide) await preferences.setBool('cloudConversion.hideQualityNote', true);
  }
}
