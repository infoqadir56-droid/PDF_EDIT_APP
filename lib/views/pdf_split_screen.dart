import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../controllers/library_controller.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/conversion_job.dart';
import '../services/split_plan.dart';
import '../services/pdf_thumbnail_cache.dart';
import '../services/conversion_notifications.dart';
import '../services/conversion_strings.dart';
import 'conversion_progress_dialog.dart';
import 'folder_contents_screen.dart';

class PdfSplitScreen extends StatefulWidget {
  const PdfSplitScreen({
    super.key,
    required this.filePath,
    required this.controller,
  });
  final String filePath;
  final LibraryController controller;

  @override
  State<PdfSplitScreen> createState() => _PdfSplitScreenState();
}

class _PdfSplitScreenState extends State<PdfSplitScreen> {
  late final PdfThumbnailCache _thumbnails = PdfThumbnailCache(
    widget.filePath,
  );
  final Set<int> _cuts = {};
  final TextEditingController _everyController = TextEditingController(
    text: '1',
  );
  Set<int> _manualCuts = {};
  bool _splitEvery = false;
  String? _everyError;
  int? _pageCount;
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    _loadDocument();
  }

  Future<void> _loadDocument() async {
    try {
      final count = await _thumbnails.pageCount;
      if (count < 1) throw const FormatException('PDF has no pages.');
      if (mounted) setState(() => _pageCount = count);
    } catch (error) {
      if (mounted) {
        setState(() => _loadError = error);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context).splitOpenFailed),
            ),
          );
          Navigator.of(context).pop();
        });
      }
    }
  }

  @override
  void dispose() {
    _thumbnails.dispose();
    _everyController.dispose();
    super.dispose();
  }

  void _toggleCut(int afterPage) {
    setState(() {
      if (_splitEvery) {
        _splitEvery = false;
        _cuts
          ..clear()
          ..addAll(_manualCuts);
      }
      if (!_cuts.add(afterPage)) _cuts.remove(afterPage);
    });
  }

  int? get _everyValue => int.tryParse(_everyController.text.trim());

  bool get _validEveryValue {
    final value = _everyValue;
    return value != null && value >= 1 && value < (_pageCount ?? 1);
  }

  void _setEvery(bool enabled) {
    setState(() {
      if (enabled) {
        _manualCuts = Set<int>.of(_cuts);
        _splitEvery = true;
        _recalculateEvery();
      } else {
        _splitEvery = false;
        _cuts
          ..clear()
          ..addAll(_manualCuts);
      }
    });
  }

  void _recalculateEvery() {
    final value = _everyValue;
    final maximum = (_pageCount ?? 1) - 1;
    _everyError = value == null || value < 1 || value > maximum
        ? 'Enter a number from 1 to $maximum'
        : null;
    if (_splitEvery) {
      _cuts
        ..clear()
        ..addAll(SplitPlan.cutsForEvery(value ?? 0, _pageCount ?? 0));
    }
  }

  Future<void> _startSplit() async {
    final strings = ConversionStrings(Localizations.localeOf(context));
    try {
      await ConversionNotifications.explainAndRequest(context);
      if (!mounted) return;
      final job = await widget.controller.conversions.start('split', [
        widget.filePath,
      ], splitCuts: _cuts);
      if (!mounted) return;
      final result = await showConversionProgressDialog(
        context,
        widget.controller,
        job,
      );
      if (!mounted) return;
      if (result == ConversionDialogAction.stopped) {
        await widget.controller.conversions.cancel(job.id);
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(strings.text('stopped'))));
        }
      } else if (result == ConversionDialogAction.completed) {
        final completed = widget.controller.conversions.jobs.firstWhere(
          (candidate) => candidate.id == job.id,
        );
        final folderPath = File(completed.outputPath).parent.path;
        final folders = widget.controller.items.where(
          (item) => item.kind == 'folder' && item.path == folderPath,
        );
        if (folders.isEmpty) {
          throw StateError(
            'The split output folder was not added to the library.',
          );
        }
        final folder = folders.first;
        final navigator = Navigator.of(context);
        navigator.pop();
        await navigator.push<void>(
          MaterialPageRoute(
            builder: (_) => FolderContentsScreen(
              folder: folder,
              controller: widget.controller,
              showSplitComplete: true,
            ),
          ),
        );
      } else if (result == ConversionDialogAction.background) {
        Navigator.pop(context);
      } else if (result == ConversionDialogAction.failed) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.text('failed'))));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              strings.text('startFailed').replaceAll('{error}', '$error'),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).splitPdfTitle),
        centerTitle: true,
      ),
      body: _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  AppLocalizations.of(context).splitOpenFailed,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            )
          : _pageCount == null
          ? const Center(child: CircularProgressIndicator())
          : _pageCount == 1
          ? Center(child: Text(AppLocalizations.of(context).splitSinglePage))
          : _pageGrid(theme),
      bottomNavigationBar: _pageCount != null && _pageCount! > 1
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 10),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 34,
                              child: Transform.scale(
                                scale: .88,
                                child: Checkbox(
                                  value: _splitEvery,
                                  onChanged: (value) =>
                                      _setEvery(value ?? false),
                                ),
                              ),
                            ),
                            Text(AppLocalizations.of(context).splitEvery),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 56,
                              child: TextField(
                                controller: _everyController,
                                textAlign: TextAlign.center,
                                keyboardType: TextInputType.number,
                                onTapOutside: (_) => FocusManager
                                    .instance
                                    .primaryFocus
                                    ?.unfocus(),
                                onChanged: (_) => setState(_recalculateEvery),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    vertical: 9,
                                    horizontal: 4,
                                  ),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(AppLocalizations.of(context).splitPageUnit),
                          ],
                        ),
                        if (_everyError != null)
                          SizedBox(
                            width: 180,
                            child: Text(
                              AppLocalizations.of(
                                context,
                              ).splitEveryHint.replaceAll(
                                '{max}',
                                '${(_pageCount ?? 1) - 1}',
                              ),
                              style: TextStyle(
                                color: theme.colorScheme.error,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                    FilledButton(
                      onPressed: _cuts.isNotEmpty && _validEveryValue
                          ? _startSplit
                          : null,
                      style: FilledButton.styleFrom(
                        shape: const StadiumBorder(),
                        minimumSize: const Size(68, 48),
                      ),
                      child: Text(AppLocalizations.of(context).toolSplit),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _pageGrid(ThemeData theme) {
    final count = _pageCount!;
    final rows = (count + 1) ~/ 2;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      itemCount: rows,
      itemBuilder: (context, row) {
        final first = row * 2 + 1;
        final second = first + 1;
        return Padding(
          padding: const EdgeInsets.only(bottom: 28),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _pageCard(first, theme)),
              _cutMarker(first, count, theme),
              if (second <= count) ...[
                Expanded(child: _pageCard(second, theme)),
                _cutMarker(second, count, theme),
              ] else
                const Expanded(child: SizedBox()),
            ],
          ),
        );
      },
    );
  }

  Widget _pageCard(int pageNumber, ThemeData theme) {
    final highlighted = _cuts.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: highlighted
            ? theme.colorScheme.primaryContainer.withValues(alpha: .65)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: .72,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border.all(color: theme.colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: FutureBuilder<Uint8List?>(
                  future: _thumbnails.render(pageNumber),
                  builder: (context, snapshot) => snapshot.data == null
                      ? Center(
                          child: Icon(
                            Icons.picture_as_pdf_outlined,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        )
                      : Image.memory(
                          snapshot.data!,
                          fit: BoxFit.contain,
                          gaplessPlayback: true,
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text('$pageNumber', style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }

  Widget _cutMarker(int afterPage, int pageCount, ThemeData theme) {
    if (afterPage >= pageCount) return const SizedBox(width: 44);
    final active = _cuts.contains(afterPage);
    final availableWidth = MediaQuery.sizeOf(context).width - 136;
    final markerHeight = (availableWidth / 2 / .72 + 35).clamp(120.0, 480.0);
    return SizedBox(
      width: 44,
      height: markerHeight,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Center(
              child: CustomPaint(
                size: Size(2, markerHeight),
                painter: _CutLinePainter(
                  active
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outlineVariant,
                  active,
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: AppLocalizations.of(
              context,
            ).splitCutAfterPage.replaceAll('{page}', '$afterPage'),
            selected: active,
            child: Material(
              color: active
                  ? theme.colorScheme.primary
                  : theme.colorScheme.surface,
              shape: CircleBorder(
                side: BorderSide(
                  color: active
                      ? theme.colorScheme.primary
                      : theme.colorScheme.primary,
                ),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _toggleCut(afterPage),
                child: SizedBox.square(
                  dimension: 44,
                  child: Icon(
                    Icons.content_cut,
                    size: 20,
                    color: active
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CutLinePainter extends CustomPainter {
  const _CutLinePainter(this.color, this.active);
  final Color color;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    if (active) {
      canvas.drawLine(
        Offset(size.width / 2, 0),
        Offset(size.width / 2, size.height),
        paint,
      );
    } else {
      for (var y = 0.0; y < size.height; y += 12) {
        canvas.drawLine(
          Offset(size.width / 2, y),
          Offset(size.width / 2, (y + 6).clamp(0, size.height).toDouble()),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CutLinePainter oldDelegate) =>
      color != oldDelegate.color || active != oldDelegate.active;
}

