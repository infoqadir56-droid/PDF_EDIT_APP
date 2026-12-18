import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import 'package:pdfx/pdfx.dart' as pdfx;
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

import '../../models/conversion_job.dart';
import '../converter.dart';
import '../reduce_level.dart';
import '../reduce_result.dart';

class ReduceConverter implements Converter {
  const ReduceConverter();

  @override
  Future<File> convert(
    ConversionJob job,
    void Function(double) onProgress,
    CancelToken cancel,
  ) async {
    if (job.sourceFiles.length != 1) {
      throw const FormatException('Select one PDF file.');
    }
    final source = File(job.sourceFiles.single);
    if (!await source.exists()) throw const FileSystemException('PDF not found.');
    final originalSize = await source.length();
    final temporaryOutput = File('${job.outputPath}.partial');
    final level = ReduceLevelConfig.fromName(job.reduceLevel);
    final config = ReduceLevelConfig.forLevel(level);

    final events = ReceivePort();
    final done = Completer<_Inspection>();
    SendPort? cancelPort;
    events.listen((message) {
      if (message is! List || message.isEmpty) return;
      switch (message[0]) {
        case 'cancelPort':
          cancelPort = message[1] as SendPort;
          break;
        case 'progress':
          onProgress((message[1] as num).toDouble() * .35);
          break;
        case 'done':
          if (!done.isCompleted) {
            done.complete(_Inspection(message[1] as int, message[2] as bool));
          }
          break;
        case 'error':
          if (!done.isCompleted) done.completeError(StateError(message[1] as String));
          break;
        case 'cancelled':
          if (!done.isCompleted) done.completeError(const ConversionCancelledException());
          break;
      }
    });
    final worker = await Isolate.spawn<List<Object?>>(
      _inspectAndRewrite,
      <Object?>[
        events.sendPort,
        source.path,
        temporaryOutput.path,
      ],
    );
    final cancelTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (cancel.isCancelled) cancelPort?.send(null);
    });
    Directory? tempDirectory;
    try {
      final inspection = await done.future;
      if (cancel.isCancelled) throw const ConversionCancelledException();
      if (inspection.hasSelectableText) {
        onProgress(.9);
      } else {
        final pdf = await pdfx.PdfDocument.openFile(source.path);
        tempDirectory = await Directory.systemTemp.createTemp('paper_reduce_');
        try {
          for (var i = 1; i <= inspection.pageCount; i++) {
            if (cancel.isCancelled) throw const ConversionCancelledException();
            final page = await pdf.getPage(i);
            try {
              final targetScale = config.imageDpi / 72 * config.scaleFactor;
              final rendered = await page.render(
                width: page.width * targetScale,
                height: page.height * targetScale,
                format: pdfx.PdfPageImageFormat.jpeg,
                quality: config.jpegQuality,
              );
              if (rendered == null || rendered.bytes.isEmpty) {
                throw StateError('Could not render PDF page $i.');
              }
              await File('${tempDirectory.path}${Platform.pathSeparator}$i.jpg')
                  .writeAsBytes(rendered.bytes, flush: true);
            } finally {
              await page.close();
            }
            onProgress(.35 + .5 * i / inspection.pageCount);
          }
        } finally {
          await pdf.close();
        }
        if (cancel.isCancelled) throw const ConversionCancelledException();
        final dimensions = <List<double>>[];
        final metadataPdf = await pdfx.PdfDocument.openFile(source.path);
        try {
          for (var i = 1; i <= inspection.pageCount; i++) {
            final page = await metadataPdf.getPage(i);
            dimensions.add([page.width, page.height]);
            await page.close();
          }
        } finally {
          await metadataPdf.close();
        }
        await Isolate.run(() => _writeRasterPdf(<Object?>[
          tempDirectory!.path,
          temporaryOutput.path,
          dimensions,
        ]));
        onProgress(.95);
      }
      if (cancel.isCancelled) throw const ConversionCancelledException();
      if (!await temporaryOutput.exists()) {
        throw StateError('The reduced PDF was not created.');
      }
      final reducedSize = await temporaryOutput.length();
      if (!isWorthSavingReducedPdf(originalSize, reducedSize)) {
        await temporaryOutput.delete();
        throw const ReduceAlreadyOptimizedException();
      }
      final output = await temporaryOutput.rename(job.outputPath);
      onProgress(1);
      return output;
    } catch (_) {
      if (await temporaryOutput.exists()) await temporaryOutput.delete();
      final output = File(job.outputPath);
      if (await output.exists()) await output.delete();
      rethrow;
    } finally {
      cancelTimer.cancel();
      events.close();
      worker.kill(priority: Isolate.immediate);
      if (tempDirectory != null && await tempDirectory.exists()) {
        await tempDirectory.delete(recursive: true);
      }
    }
  }
}

class _Inspection {
  const _Inspection(this.pageCount, this.hasSelectableText);
  final int pageCount;
  final bool hasSelectableText;
}

void _inspectAndRewrite(List<Object?> args) async {
  final reply = args[0] as SendPort;
  final cancelEvents = ReceivePort();
  var cancelled = false;
  cancelEvents.listen((_) => cancelled = true);
  reply.send(['cancelPort', cancelEvents.sendPort]);
  sf.PdfDocument? document;
  try {
    final bytes = await File(args[1] as String).readAsBytes();
    document = sf.PdfDocument(inputBytes: bytes);
    final count = document.pages.count;
    if (count < 1) throw const FormatException('This PDF has no pages.');
    var hasText = false;
    for (var index = 0; index < count; index++) {
      if (cancelled) {
        reply.send(['cancelled']);
        return;
      }
      final text = sf.PdfTextExtractor(document).extractText(
        startPageIndex: index,
        endPageIndex: index,
      );
      hasText |= text.trim().isNotEmpty;
      reply.send(['progress', (index + 1) / count]);
    }
    if (!hasText) {
      reply.send(['done', count, false]);
      return;
    }
    document.fileStructure.incrementalUpdate = false;
    document.compressionLevel = sf.PdfCompressionLevel.best;
    final outputBytes = await document.save();
    if (cancelled) {
      reply.send(['cancelled']);
      return;
    }
    await File(args[2] as String).writeAsBytes(outputBytes, flush: true);
    reply.send(['done', count, true]);
  } catch (error) {
    reply.send(['error', error.toString()]);
  } finally {
    document?.dispose();
    cancelEvents.close();
  }
}

Future<void> _writeRasterPdf(List<Object?> args) async {
  final imageDirectory = args[0] as String;
  final outputPath = args[1] as String;
  final dimensions = (args[2] as List).cast<List<double>>();
  final document = sf.PdfDocument();
  try {
    for (var index = 0; index < dimensions.length; index++) {
      final size = dimensions[index];
      document.pageSettings.size = Size(size[0], size[1]);
      final page = document.pages.add();
      final bytes = await File('$imageDirectory${Platform.pathSeparator}${index + 1}.jpg').readAsBytes();
      page.graphics.drawImage(
        sf.PdfBitmap(bytes),
        Rect.fromLTWH(0, 0, size[0], size[1]),
      );
    }
    await File(outputPath).writeAsBytes(await document.save(), flush: true);
  } finally {
    document.dispose();
  }
}
