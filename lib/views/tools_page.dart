import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../controllers/library_controller.dart';
import 'tool_file_picker_page.dart';
import 'pdf_merge_screen.dart';
import 'pdf_split_screen.dart';
import 'pdf_crop_screen.dart';
import 'pdf_extract_screen.dart';
import 'reduce_file_size_sheet.dart';
import 'conversion_progress_dialog.dart';
import '../services/conversion_notifications.dart';
import '../services/conversion_strings.dart';
import '../services/cloud_conversion_consent.dart';
import '../services/converters/cloudconvert_converter.dart';
import '../services/reduce_level.dart';
import '../services/reduce_result.dart';
import '../models/library_item.dart';
import 'pdf_workspace_page.dart';

enum ToolIconKind {
  pdfWord,
  pdfExcel,
  pdfPowerPoint,
  pdfText,
  pdfRtf,
  pdfJpg,
  pdfPng,
  wordPdf,
  excelPdf,
  powerPointPdf,
  textPdf,
  rtfPdf,
  markdownPdf,
  imagesPdf,
  merge,
  split,
  reduce,
  zip,
  extract,
  crop,
}

class ToolItem {
  const ToolItem(this.id, this.label, this.icon);

  final String id;
  final String Function(AppLocalizations) label;
  final ToolIconKind icon;
}

ToolPickerConfig configForTool(ToolItem item) {
  final id = item.id;
  if (id == 'imagesPdf') {
    return const ToolPickerConfig(
      extensions: ['jpg', 'jpeg', 'png', 'webp', 'heic', 'bmp'],
      multiple: true,
      photos: true,
    );
  }
  if (id == 'merge') {
    return const ToolPickerConfig(
      extensions: ['pdf'],
      multiple: true,
      minimum: 2,
    );
  }
  if (id == 'zip') {
    return const ToolPickerConfig(extensions: [], multiple: true);
  }
  final extensions = switch (id) {
    'wordPdf' => ['doc', 'docx'],
    'excelPdf' => ['xls', 'xlsx'],
    'powerPointPdf' => ['ppt', 'pptx'],
    'textPdf' => ['txt'],
    'rtfPdf' => ['rtf'],
    'markdownPdf' => ['md', 'markdown'],
    _ => ['pdf'],
  };
  return ToolPickerConfig(extensions: extensions);
}

final _convertFromPdf = <ToolItem>[
  ToolItem('pdfWord', (l) => l.toolPdfToWord, ToolIconKind.pdfWord),
  ToolItem('pdfExcel', (l) => l.toolPdfToExcel, ToolIconKind.pdfExcel),
  ToolItem(
    'pdfPowerPoint',
    (l) => l.toolPdfToPowerPoint,
    ToolIconKind.pdfPowerPoint,
  ),
  ToolItem('pdfText', (l) => l.toolPdfToTxt, ToolIconKind.pdfText),
  ToolItem('pdfRtf', (l) => l.toolPdfToRtf, ToolIconKind.pdfRtf),
  ToolItem('pdfJpg', (l) => l.toolPdfToJpg, ToolIconKind.pdfJpg),
  ToolItem('pdfPng', (l) => l.toolPdfToPng, ToolIconKind.pdfPng),
];

final _convertToPdf = <ToolItem>[
  ToolItem('wordPdf', (l) => l.toolWordToPdf, ToolIconKind.wordPdf),
  ToolItem('excelPdf', (l) => l.toolExcelToPdf, ToolIconKind.excelPdf),
  ToolItem(
    'powerPointPdf',
    (l) => l.toolPowerPointToPdf,
    ToolIconKind.powerPointPdf,
  ),
  ToolItem('textPdf', (l) => l.toolTxtToPdf, ToolIconKind.textPdf),
  ToolItem('rtfPdf', (l) => l.toolRtfToPdf, ToolIconKind.rtfPdf),
  ToolItem('markdownPdf', (l) => l.toolMarkdownToPdf, ToolIconKind.markdownPdf),
  ToolItem('imagesPdf', (l) => l.toolImagesToPdf, ToolIconKind.imagesPdf),
];

final _otherTools = <ToolItem>[
  ToolItem('merge', (l) => l.toolMerge, ToolIconKind.merge),
  ToolItem('split', (l) => l.toolSplit, ToolIconKind.split),
  ToolItem('reduce', (l) => l.toolReduceFileSize, ToolIconKind.reduce),
  ToolItem('zip', (l) => l.toolCompressToZip, ToolIconKind.zip),
  ToolItem('extract', (l) => l.toolExtractPages, ToolIconKind.extract),
  ToolItem('crop', (l) => l.toolCropPages, ToolIconKind.crop),
];

class ToolsPage extends StatelessWidget {
  const ToolsPage({super.key, required this.controller});
  final LibraryController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      children: [
        SizedBox(
          height: 56,
          child: Center(
            child: Text(
              l10n.toolsTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final columns = width < 500
                  ? 4
                  : ((width - 32 + 8) / 84).floor().clamp(6, 10);
              return CustomScrollView(
                key: const PageStorageKey<String>('tools-page-scroll'),
                slivers: [
                  const SliverToBoxAdapter(child: SizedBox(height: 1)),
                  _section(
                    context,
                    l10n.toolsConvertFromPdf,
                    _convertFromPdf,
                    columns,
                    first: true,
                  ),
                  _section(
                    context,
                    l10n.toolsConvertToPdf,
                    _convertToPdf,
                    columns,
                  ),
                  _section(context, l10n.toolsOthers, _otherTools, columns),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _section(
    BuildContext context,
    String title,
    List<ToolItem> items,
    int columns, {
    bool first = false,
  }) {
    final theme = Theme.of(context);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, first ? 12 : 34, 16, 12),
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w400,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate(
              (context, index) =>
                  ToolCard(item: items[index], controller: controller),
              childCount: items.length,
            ),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 8,
              mainAxisSpacing: 15,
              mainAxisExtent: 108,
            ),
          ),
        ),
      ],
    );
  }
}

class ToolCard extends StatelessWidget {
  const ToolCard({super.key, required this.item, required this.controller});

  final ToolItem item;
  final LibraryController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = item.label(AppLocalizations.of(context));
    final smallTypeLabel =
        item.id == 'pdfPowerPoint' || item.id == 'powerPointPdf';
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          if (item.id == 'merge') {
            await Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => PdfMergeScreen(controller: controller),
              ),
            );
            return;
          }
          final paths = await Navigator.push<List<String>>(
            context,
            MaterialPageRoute(
              builder: (_) => ToolFilePickerPage(
                item: item,
                config: configForTool(item),
                controller: controller,
              ),
            ),
          );
          if (!context.mounted) return;
          String? selectedReduceLevel;
          if (item.id == 'split' && paths != null && paths.isNotEmpty) {
            await Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => PdfSplitScreen(filePath: paths.first, controller: controller),
              ),
            );
            return;
          }
          if (item.id == 'crop' && paths != null && paths.isNotEmpty) {
            await Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => PdfCropScreen(filePath: paths.first, controller: controller),
              ),
            );
            return;
          }
          if (item.id == 'extract' && paths != null && paths.isNotEmpty) {
            await Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => PdfExtractScreen(
                  filePath: paths.first,
                  controller: controller,
                ),
              ),
            );
            return;
          }
          if (item.id == 'reduce' && paths != null && paths.isNotEmpty) {
            final level = await showModalBottomSheet<int>(
              context: context,
              isScrollControlled: true,
              useSafeArea: false,
              backgroundColor: Theme.of(context).colorScheme.surface,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              builder: (_) => const ReduceFileSizeSheet(),
            );
            if (level == null) return;
            selectedReduceLevel = ReduceLevel.values[level].name;
          }
          if (paths == null ||
              (!_convertibleTool(item.id) && item.id != 'reduce' && item.id != 'zip')) {
            return;
          }
          final strings = ConversionStrings(Localizations.localeOf(context));
          try {
            if (CloudConvertNaming.formatsFor(item.id) != null &&
                !await CloudConversionConsent.request(context)) {
              return;
            }
            if (!context.mounted) return;
            await ConversionNotifications.explainAndRequest(context);
            if (!context.mounted) return;
            final job = await controller.conversions.start(
              item.id,
              paths,
              reduceLevel: selectedReduceLevel,
            );
            if (!context.mounted) return;
            final result = await showConversionProgressDialog(
              context,
              controller,
              job,
            );
            if (!context.mounted) return;
            if (result == ConversionDialogAction.completed) {
              final completed = controller.conversions.jobs
                  .where((entry) => entry.id == job.id);
              final warning = completed.isEmpty ? null : completed.first.warning;
              if (item.id == 'reduce') {
                if (warning == 'REDUCE_ALREADY_OPTIMIZED') {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(AppLocalizations.of(context).reduceAlreadyOptimized)),
                  );
                } else {
                  final output = File(job.outputPath);
                  if (await output.exists()) {
                    final originalSize = await File(paths.single).length();
                    final reducedSize = await output.length();
                    final matchingItems = controller.items.where((entry) => entry.path == output.path).toList();
                    final itemToOpen = matchingItems.isEmpty ? null : matchingItems.first;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        duration: const Duration(seconds: 3),
                        persist: false,
                        content: Text(AppLocalizations.of(context).reduceResultMessage(
                          reduceSizeLabel(originalSize),
                          reduceSizeLabel(reducedSize),
                          percentSmaller(originalSize, reducedSize),
                        )),
                        action: itemToOpen == null
                            ? null
                            : SnackBarAction(
                                label: AppLocalizations.of(context).reduceOpen,
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => PdfWorkspacePage(item: itemToOpen),
                                  ),
                                ),
                              ),
                      ),
                    );
                  }
                }
              } else if (item.id == 'zip') {
                final output = File(job.outputPath);
                if (await output.exists()) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(AppLocalizations.of(context).zipCreated(paths.length, _zipSize(await output.length())))),
                  );
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(strings.text(warning ?? 'conversionSavedToFiles'))),
                );
              }
            }
            if (result == ConversionDialogAction.completed &&
                const {
                  'pdfWord',
                  'pdfExcel',
                  'pdfPowerPoint',
                }.contains(item.id)) {
              await CloudConversionConsent.showQualityNote(context);
            }
            if (result == ConversionDialogAction.stopped) {
              await controller.conversions.cancel(job.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(strings.text('stopped'))),
                );
              }
            }
            if (result == ConversionDialogAction.failed && (item.id == 'reduce' || item.id == 'zip')) {
              final errors = controller.conversions.jobs
                  .where((entry) => entry.id == job.id)
                  .map((entry) => entry.error)
                  .toList();
              final error = errors.isEmpty ? null : errors.first;
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(item.id == 'zip'
                      ? (error == 'ZIP_LOW_STORAGE'
                          ? AppLocalizations.of(context).zipLowStorage
                          : AppLocalizations.of(context).zipFailure)
                      : AppLocalizations.of(context).reduceFailure + (error == null ? '' : ' ($error)'))),
                );
              }
            }
          } catch (error) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    strings.text('startFailed').replaceAll('{error}', '$error'),
                  ),
                ),
              );
            }
          }
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.colorScheme.outlineVariant),
            boxShadow: theme.brightness == Brightness.light
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .025),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          padding: const EdgeInsets.fromLTRB(4, 9, 4, 7),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              ToolIcon(kind: item.icon),
              const SizedBox(height: 5),
              Expanded(
                child: Center(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    softWrap: true,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontSize: smallTypeLabel ? 12 : 13,
                      height: 1.2,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

bool _convertibleTool(String id) => <String>{
  'pdfWord',
  'pdfExcel',
  'pdfPowerPoint',
  'pdfText',
  'pdfRtf',
  'pdfJpg',
  'pdfPng',
  'wordPdf',
  'excelPdf',
  'powerPointPdf',
  'textPdf',
  'rtfPdf',
  'markdownPdf',
  'imagesPdf',
}.contains(id);

String _zipSize(int bytes) => bytes >= 1024 * 1024
    ? '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB'
    : '${(bytes / 1024).toStringAsFixed(0)} KB';

class ToolIcon extends StatelessWidget {
  const ToolIcon({super.key, required this.kind});

  final ToolIconKind kind;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 54,
    height: 48,
    child: CustomPaint(painter: _ToolIconPainter(kind)),
  );
}

class _ToolIconPainter extends CustomPainter {
  const _ToolIconPainter(this.kind);
  final ToolIconKind kind;

  static const _pdfGrey = Color(0xFFE5E7E9);
  static const _coral = Color(0xFFE95555);
  static const _colors = <ToolIconKind, Color>{
    ToolIconKind.pdfWord: Color(0xFF42A5E8),
    ToolIconKind.wordPdf: Color(0xFF42A5E8),
    ToolIconKind.pdfExcel: Color(0xFF4BB99C),
    ToolIconKind.excelPdf: Color(0xFF4BB99C),
    ToolIconKind.pdfPowerPoint: Color(0xFFED7052),
    ToolIconKind.powerPointPdf: Color(0xFFED7052),
    ToolIconKind.pdfText: Color(0xFFF2A82F),
    ToolIconKind.textPdf: Color(0xFFF2A82F),
    ToolIconKind.pdfRtf: Color(0xFF9872D0),
    ToolIconKind.rtfPdf: Color(0xFF9872D0),
    ToolIconKind.pdfJpg: Color(0xFFF3944D),
    ToolIconKind.pdfPng: Color(0xFFF3944D),
    ToolIconKind.markdownPdf: Color(0xFFE65B5B),
    ToolIconKind.imagesPdf: Color(0xFFF3944D),
  };

  @override
  void paint(Canvas canvas, Size size) {
    if (kind.index >= ToolIconKind.merge.index) {
      _paintOther(canvas, size);
      return;
    }
    final fromPdf = kind.index <= ToolIconKind.pdfPng.index;
    final badgeColor = _colors[kind]!;
    final backX = fromPdf ? 8.0 : 27.0;
    final frontX = fromPdf ? 27.0 : 7.0;
    _document(canvas, backX, 5, _pdfGrey, badge: true);
    final letter = switch (kind) {
      ToolIconKind.pdfWord || ToolIconKind.wordPdf => 'W',
      ToolIconKind.pdfExcel || ToolIconKind.excelPdf => 'X',
      ToolIconKind.pdfPowerPoint || ToolIconKind.powerPointPdf => 'O',
      ToolIconKind.pdfText || ToolIconKind.textPdf => 'T',
      ToolIconKind.pdfRtf || ToolIconKind.rtfPdf => 'R',
      ToolIconKind.markdownPdf => 'MD',
      _ => '',
    };
    _document(
      canvas,
      frontX,
      17,
      badgeColor,
      letter: letter,
      picture:
          kind == ToolIconKind.pdfJpg ||
          kind == ToolIconKind.pdfPng ||
          kind == ToolIconKind.imagesPdf,
    );
  }

  void _document(
    Canvas canvas,
    double x,
    double y,
    Color color, {
    String? letter,
    bool picture = false,
    bool badge = false,
  }) {
    final page = Path()
      ..moveTo(x, y)
      ..lineTo(x + 19, y)
      ..lineTo(x + 29, y + 10)
      ..lineTo(x + 29, y + 34)
      ..lineTo(x, y + 34)
      ..close();
    canvas.drawPath(page, Paint()..color = color);
    if (badge) {
      final mark = Paint()
        ..color = _coral.withValues(alpha: .35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(Rect.fromLTWH(x + 5, y + 9, 9, 13), .4, 4.5, false, mark);
      return;
    }
    final badgeRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x + 1, y + 1, 27, 29),
      const Radius.circular(3),
    );
    canvas.drawRRect(badgeRect, Paint()..color = color);
    if (picture) {
      final white = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawCircle(
        Offset(x + 9, y + 10),
        2.2,
        Paint()..color = Colors.white,
      );
      final mountain = Path()
        ..moveTo(x + 5, y + 24)
        ..lineTo(x + 12, y + 16)
        ..lineTo(x + 17, y + 21)
        ..lineTo(x + 21, y + 16)
        ..lineTo(x + 26, y + 24);
      canvas.drawPath(mountain, white);
      return;
    }
    _text(
      canvas,
      letter ?? '',
      Offset(x + (letter == 'MD' ? 3 : 7), y + 7),
      letter == 'MD' ? 10 : 17,
      Colors.white,
      FontWeight.w700,
    );
  }

  void _paintOther(Canvas canvas, Size size) {
    final page = RRect.fromRectAndRadius(
      const Rect.fromLTWH(12, 5, 30, 38),
      const Radius.circular(3),
    );
    canvas.drawRRect(page, Paint()..color = const Color(0xFFF7F7F7));
    final line = Paint()
      ..color = _coral
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    switch (kind) {
      case ToolIconKind.merge:
        canvas.drawRect(
          const Rect.fromLTWH(5, 12, 29, 27),
          Paint()..color = _pdfGrey,
        );
        canvas.drawRect(
          const Rect.fromLTWH(20, 12, 29, 27),
          Paint()..color = _pdfGrey,
        );
        canvas.drawCircle(const Offset(27, 25), 7, Paint()..color = _coral);
        _text(
          canvas,
          '+',
          const Offset(24, 17),
          14,
          Colors.white,
          FontWeight.w700,
        );
        _text(canvas, 'PDF', const Offset(17, 27), 9, _coral, FontWeight.w700);
      case ToolIconKind.split:
        _text(canvas, '✂', const Offset(17, 14), 24, _coral, FontWeight.w500);
      case ToolIconKind.reduce:
        _text(canvas, 'PDF', const Offset(17, 16), 10, _coral, FontWeight.w700);
        canvas.drawLine(const Offset(5, 24), const Offset(14, 24), line);
        canvas.drawLine(const Offset(5, 24), const Offset(9, 20), line);
        canvas.drawLine(const Offset(5, 24), const Offset(9, 28), line);
        canvas.drawLine(const Offset(48, 24), const Offset(39, 24), line);
        canvas.drawLine(const Offset(48, 24), const Offset(44, 20), line);
        canvas.drawLine(const Offset(48, 24), const Offset(44, 28), line);
      case ToolIconKind.zip:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(11, 9, 32, 32),
            const Radius.circular(5),
          ),
          Paint()..color = _coral,
        );
        for (var y = 12.0; y < 27; y += 5) {
          canvas.drawRect(
            Rect.fromLTWH(26, y, 3, 3),
            Paint()..color = Colors.white,
          );
        }
        _text(
          canvas,
          'ZIP',
          const Offset(18, 28),
          11,
          Colors.white,
          FontWeight.w700,
        );
      case ToolIconKind.extract:
        canvas.drawLine(const Offset(27, 34), const Offset(27, 12), line);
        canvas.drawLine(const Offset(27, 12), const Offset(19, 20), line);
        canvas.drawLine(const Offset(27, 12), const Offset(35, 20), line);
      case ToolIconKind.crop:
        canvas.drawLine(const Offset(18, 8), const Offset(18, 31), line);
        canvas.drawLine(const Offset(18, 31), const Offset(41, 31), line);
        canvas.drawLine(const Offset(25, 7), const Offset(25, 24), line);
        canvas.drawLine(const Offset(25, 24), const Offset(43, 24), line);
      default:
        break;
    }
  }

  void _text(
    Canvas canvas,
    String value,
    Offset offset,
    double fontSize,
    Color color,
    FontWeight weight,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontSize: fontSize,
          color: color,
          fontWeight: weight,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _ToolIconPainter oldDelegate) =>
      oldDelegate.kind != kind;
}
