import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/generated/app_localizations.dart';

class AiConsent {
  static Future<bool> request(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('ai.consent.v1') == true) return true;
    if (!context.mounted) return false;
    final l10n = AppLocalizations.of(context);
    final agreed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.aiConsentTitle),
        content: Text(l10n.aiConsentBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.aiAgree),
          ),
        ],
      ),
    );
    if (agreed == true) await prefs.setBool('ai.consent.v1', true);
    return agreed == true;
  }
}
