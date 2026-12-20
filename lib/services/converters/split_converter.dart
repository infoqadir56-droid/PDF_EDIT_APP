import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' show Offset;

import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

import '../../models/conversion_job.dart';
import '../converter.dart';
import '../split_plan.dart';

class SplitConverter implements Converter {
  const SplitConverter();

  @override
  Future<File> convert(
    ConversionJob job,
    void Function(double) onProgress,
    CancelToken cancel,
  ) async {
    if (job.sourceFiles.length != 1) {
      throw const FormatException('Select one PDF to split.');
    }
    final sourcePath = job.sourceFiles.single;
    final outputFolder = Directory(job.outputPath);

    final messages = ReceivePort();
    final errors = ReceivePort();
    final isolate = await Isolate.spawn<Map<String, Object?>>(
      _splitWorker,
      {
        'sourcePath': sourcePath,
        'outputPath': outputFolder.path,
        'cuts': job.splitCuts ?? const <int>[],
        'sendPort': messages.sendPort,
      },
      onExit: messages.sendPort,
      onError: errors.sendPort,
    );
    final completer = Completer<File>();
    SendPort? workerCancel;
    final cancellationPoll = Timer.periodic(const Duration(milliseconds: 100), (
      _,
    ) {
      if (cancel.isCancelled) workerCancel?.send('cancel');
    });
    messages.listen((message) {
      if (message == null) {
        if (!completer.isCompleted) {
          completer.completeError(
            StateError('The split worker stopped unexpectedly.'),
          );
        }
        return;
      }
      if (message is! Map) return;
      switch (message['type']) {
        case 'ready':
          workerCancel = message['cancelPort'] as SendPort;
          if (cancel.isCancelled) workerCancel!.send('cancel');
        case 'progress':
          onProgress((message['value'] as num).toDouble());
        case 'done':
          if (!completer.isCompleted)
            completer.complete(File(message['path'] as String));
        case 'cancelled':
          if (!completer.isCompleted)
            completer.completeError(const ConversionCancelledException());
        case 'error':
          if (!completer.isCompleted)
            completer.completeError(StateError(message['message'] as String));
      }
    });
    errors.listen((error) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('The split worker failed: $error'));
      }
    });
    try {
      return await completer.future;
    } finally {
      cancellationPoll.cancel();
      isolate.kill(priority: Isolate.immediate);
      messages.close();
      errors.close();
    }
  }
}

void _splitWorker(Map<String, Object?> args) async {
  final sendPort = args['sendPort'] as SendPort;
  final cancelPort = ReceivePort();
  var cancelled = false;
  cancelPort.listen((_) => cancelled = true);
  sendPort.send({'type': 'ready', 'cancelPort': cancelPort.sendPort});
  final folder = Directory(args['outputPath'] as String);
  try {
    await folder.create(recursive: true);
    final source = sf.PdfDocument(
      inputBytes: File(args['sourcePath'] as String).readAsBytesSync(),
    );
    try {
      final pageCount = source.pages.count;
      if (pageCount < 2)
        throw const FormatException('This PDF has only one page.');
      final cuts = (args['cuts'] as List).cast<int>().toSet();
      final ranges = SplitPlan.computeRanges(pageCount, cuts);
      if (ranges.length < 2)
        throw const FormatException('Select at least one cut.');
      String? firstPath;
      for (var rangeIndex = 0; rangeIndex < ranges.length; rangeIndex++) {
        await Future<void>.delayed(Duration.zero);
        if (cancelled) throw const ConversionCancelledException();
        final range = ranges[rangeIndex];
        final output = sf.PdfDocument();
        // Preserve the source page coordinates without adding PDF margins.
        output.pageSettings.margins.all = 0;
        try {
          for (
            var pageIndex = range.start - 1;
            pageIndex < range.end;
            pageIndex++
          ) {
            await Future<void>.delayed(Duration.zero);
            if (cancelled) throw const ConversionCancelledException();
            final sourcePage = source.pages[pageIndex];
            output.pageSettings
              ..size = sourcePage.size
              ..rotate = sourcePage.rotation;
            final target = output.pages.add();
            target.rotation = sourcePage.rotation;
            target.graphics.drawPdfTemplate(
              sourcePage.createTemplate(),
              Offset.zero,
              sourcePage.size,
            );
          }
          final name = SplitPlan.outputFileName(
            args['sourcePath'] as String,
            range.start,
            range.end,
          );
          final path = '${folder.path}${Platform.pathSeparator}$name';
          await File(path).writeAsBytes(await output.save(), flush: true);
          firstPath ??= path;
        } finally {
          output.dispose();
        }
        sendPort.send({
          'type': 'progress',
          'value': (rangeIndex + 1) / ranges.length,
        });
      }
      source.dispose();
      sendPort.send({'type': 'done', 'path': firstPath!});
    } catch (_) {
      source.dispose();
      rethrow;
    }
  } on ConversionCancelledException {
    if (await folder.exists()) await folder.delete(recursive: true);
    sendPort.send({'type': 'cancelled'});
  } catch (error) {
    if (await folder.exists()) await folder.delete(recursive: true);
    sendPort.send({'type': 'error', 'message': '$error'});
  } finally {
    cancelPort.close();
  }
}
