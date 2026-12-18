import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';

/// Level selection shown after a PDF is selected in the existing tool picker.
class ReduceFileSizeSheet extends StatefulWidget {
  const ReduceFileSizeSheet({super.key});

  @override
  State<ReduceFileSizeSheet> createState() => _ReduceFileSizeSheetState();
}

class _ReduceFileSizeSheetState extends State<ReduceFileSizeSheet> {
  int _selectedLevel = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final descriptions = <String>[
      l10n.reduceHighDescription,
      l10n.reduceMediumDescription,
      l10n.reduceLowDescription,
    ];
    final titles = <String>[
      l10n.reduceHighLevel,
      l10n.reduceMediumLevel,
      l10n.reduceLowLevel,
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.cancel),
                ),
                Expanded(
                  child: Text(
                    l10n.toolReduceFileSize,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 64),
              ],
            ),
            const SizedBox(height: 18),
            Material(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: colors.outlineVariant),
                borderRadius: BorderRadius.circular(16),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: List.generate(3, (index) {
                  return Column(
                    children: [
                      InkWell(
                        onTap: () => setState(() => _selectedLevel = index),
                        child: Container(
                          width: double.infinity,
                          color: _selectedLevel == index
                              ? colors.surfaceContainerHighest.withValues(
                                  alpha: .55,
                                )
                              : Colors.transparent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 18,
                          ),
                          child: Row(
                            children: [
                              Radio<int>(
                                value: index,
                                groupValue: _selectedLevel,
                                onChanged: (value) => setState(
                                  () => _selectedLevel = value ?? 0,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      titles[index],
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w500,
                                          ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      descriptions[index],
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (index < 2)
                        Divider(height: 1, color: colors.outlineVariant),
                    ],
                  );
                }),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, _selectedLevel),
                style: FilledButton.styleFrom(
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(l10n.reduceAction),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
