import 'package:material_ui/material_ui.dart';

import '../controllers/library_controller.dart';
import '../models/conversion_job.dart';
import '../l10n/generated/app_localizations.dart';
import '../services/conversion_strings.dart';

enum ConversionDialogAction { background, stopped, completed, failed }

Future<ConversionDialogAction?> showConversionProgressDialog(
  BuildContext context,
  LibraryController controller,
  ConversionJob job,
) => showDialog<ConversionDialogAction>(
  context: context,
  barrierDismissible: false,
  builder: (dialogContext) {
    var completionHandled = false;
    return Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: AnimatedBuilder(
          animation: controller.conversions,
          builder: (context, _) {
            var current = job;
            for (final entry in controller.conversions.jobs) { if (entry.id == job.id) { current = entry; break; } }
            if (current.status == ConversionStatus.done && !completionHandled) {
              completionHandled = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (dialogContext.mounted) Navigator.pop(dialogContext, ConversionDialogAction.completed);
              });
            }
            if ((current.toolId == 'split' || current.toolId == 'reduce' || current.toolId == 'zip') && current.status == ConversionStatus.failed && !completionHandled) {
              completionHandled = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (dialogContext.mounted) Navigator.pop(dialogContext, ConversionDialogAction.failed);
              });
            }
            final l10n = AppLocalizations.of(context);
            final strings = ConversionStrings(Localizations.localeOf(context));
            final title = _title(l10n, current.toolId);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 26),
                SizedBox(
                  width: 112,
                  height: 112,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(child: CircularProgressIndicator(value: current.progress, strokeWidth: 7, backgroundColor: const Color(0xFFE8DFF7), color: const Color(0xFF348DD9), strokeCap: StrokeCap.round)),
                      Text('${(current.progress * 100).round()}%', style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _pillButton(context, strings.text('background'), () => Navigator.pop(dialogContext, ConversionDialogAction.background)),
                const SizedBox(height: 16),
                _pillButton(context, strings.text('stop'), () => Navigator.pop(dialogContext, ConversionDialogAction.stopped)),
              ],
            );
          },
        ),
      ),
    ),
    );
  },
);

Widget _pillButton(BuildContext context, String label, VoidCallback onPressed) => SizedBox(
  width: double.infinity,
  height: 54,
  child: FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF348DD9), shape: const StadiumBorder(), textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
    child: Text(label, textAlign: TextAlign.center),
  ),
);

String _title(AppLocalizations l10n, String toolId) => switch (toolId) {
  'pdfWord' => l10n.toolPdfToWord, 'pdfExcel' => l10n.toolPdfToExcel, 'pdfPowerPoint' => l10n.toolPdfToPowerPoint,
  'pdfText' => l10n.toolPdfToTxt, 'pdfRtf' => l10n.toolPdfToRtf, 'pdfJpg' => l10n.toolPdfToJpg, 'pdfPng' => l10n.toolPdfToPng,
  'wordPdf' => l10n.toolWordToPdf, 'excelPdf' => l10n.toolExcelToPdf, 'powerPointPdf' => l10n.toolPowerPointToPdf,
  'textPdf' => l10n.toolTxtToPdf, 'rtfPdf' => l10n.toolRtfToPdf, 'markdownPdf' => l10n.toolMarkdownToPdf, 'imagesPdf' => l10n.toolImagesToPdf,
  'split' => l10n.splitPdfTitle,
  'zip' => l10n.toolCompressToZip,
  _ => 'Converting file',
};
