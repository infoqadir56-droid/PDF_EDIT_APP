import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../../models/conversion_job.dart';
import '../converter.dart';
import '../zip_archive_utils.dart';

class ZipConverter implements Converter {
  const ZipConverter();

  @override
  Future<File> convert(
    ConversionJob job,
    void Function(double) onProgress,
    CancelToken cancel,
  ) async {
    if (job.sourceFiles.isEmpty) {
      throw const FormatException('Select at least one file.');
    }
    final names = uniqueZipEntryNames(job.sourceFiles);
    var totalBytes = 0;
    for (final path in job.sourceFiles) {
      final file = File(path);
      if (!await file.exists()) throw FileSystemException('A selected file is missing.', path);
      totalBytes += await file.length();
    }
    try {
      final freeBytes = await const MethodChannel('paper/storage')
          .invokeMethod<int>('availableBytes');
      if (freeBytes != null && freeBytes < totalBytes + 32 * 1024 * 1024) {
        throw const ZipFreeSpaceException();
      }
    } on MissingPluginException {
      // Keep ZIP usable if the optional Android storage probe is unavailable.
    }
    final messages = ReceivePort();
    final errors = ReceivePort();
    final finished = Completer<File>();
    SendPort? workerCancel;
    final isolate = await Isolate.spawn<Map<String, Object?>>(
      _zipWorker,
      {
        'paths': job.sourceFiles,
        'names': names,
        'output': '${job.outputPath}.partial',
        'totalBytes': totalBytes,
        'sendPort': messages.sendPort,
      },
      onError: errors.sendPort,
    );
    final cancellationPoll = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (cancel.isCancelled) workerCancel?.send('cancel');
    });
    messages.listen((message) {
      if (message is! Map) return;
      switch (message['type']) {
        case 'ready':
          workerCancel = message['cancelPort'] as SendPort;
          break;
        case 'progress':
          onProgress((message['bytes'] as num).toDouble());
          break;
        case 'done':
          if (!finished.isCompleted) finished.complete(File(message['path'] as String));
          break;
        case 'cancelled':
          if (!finished.isCompleted) finished.completeError(const ConversionCancelledException());
          break;
        case 'error':
          if (!finished.isCompleted) finished.completeError(StateError(message['message'] as String));
          break;
      }
    });
    errors.listen((error) {
      if (!finished.isCompleted) finished.completeError(StateError('ZIP worker failed: $error'));
    });
    try {
      if (cancel.isCancelled) workerCancel?.send('cancel');
      final partial = await finished.future;
      if (cancel.isCancelled) throw const ConversionCancelledException();
      return await partial.rename(job.outputPath);
    } catch (_) {
      final partial = File('${job.outputPath}.partial');
      if (await partial.exists()) await partial.delete();
      rethrow;
    } finally {
      cancellationPoll.cancel();
      isolate.kill(priority: Isolate.immediate);
      messages.close();
      errors.close();
    }
  }
}

class ZipFreeSpaceException implements Exception {
  const ZipFreeSpaceException();
}

class _ZipEntryMeta {
  const _ZipEntryMeta(this.name, this.crc, this.compressed, this.size, this.offset, this.method, this.time, this.date);
  final String name;
  final int crc, compressed, size, offset, method, time, date;
}

void _zipWorker(Map<String, Object?> args) async {
  final send = args['sendPort'] as SendPort;
  final cancellation = ReceivePort();
  var cancelled = false;
  cancellation.listen((_) => cancelled = true);
  send.send({'type': 'ready', 'cancelPort': cancellation.sendPort});
  final paths = (args['paths'] as List).cast<String>();
  final names = (args['names'] as List).cast<String>();
  final outputPath = args['output'] as String;
  final totalBytes = args['totalBytes'] as int;
  RandomAccessFile? output;
  try {
    if (paths.length > 65535) throw StateError('ZIP supports up to 65,535 selected entries.');
    await File(outputPath).parent.create(recursive: true);
    output = await File(outputPath).open(mode: FileMode.write);
    final entries = <_ZipEntryMeta>[];
    var processed = 0;
    var reportedProgress = -1;
    for (var index = 0; index < paths.length; index++) {
      if (cancelled) throw const ConversionCancelledException();
      final input = File(paths[index]);
      if (!await input.exists()) throw FileSystemException('A selected file disappeared.', input.path);
      final stat = await input.stat();
      final size = stat.size;
      final name = names[index];
      final nameBytes = Uint8List.fromList(utf8.encode(name));
      final store = zipShouldStore(name);
      final method = store ? 0 : 8;
      final (dosTime, dosDate) = _dosDateTime(stat.modified);
      final offset = await output.position();
      await output.writeFrom(_localHeader(nameBytes.length, dosTime, dosDate, method));
      await output.writeFrom(nameBytes);

      final crc = _Crc32();
      var uncompressedSize = 0;
      final inputStream = _withCrc(input.openRead(), crc, (n) {
        processed += n;
        uncompressedSize += n;
        final progress = totalBytes == 0 ? 1.0 : processed / totalBytes;
        final bucket = (progress * 100).floor();
        if (bucket != reportedProgress) {
          reportedProgress = bucket;
          send.send({'type': 'progress', 'bytes': progress});
        }
      });
      final encodedStream = store
          ? inputStream
          : ZLibCodec(raw: true, level: 6).encoder.bind(inputStream);
      var compressedSize = 0;
      await for (final chunk in encodedStream) {
        if (cancelled) throw const ConversionCancelledException();
        compressedSize += chunk.length;
        await output.writeFrom(chunk);
      }
      if (uncompressedSize != size) {
        throw FileSystemException('A selected file changed while being zipped.', input.path);
      }
      if (size > 0xffffffff || compressedSize > 0xffffffff || offset > 0xffffffff) {
        throw StateError('ZIP64 entries over 4 GiB are not supported.');
      }
      final checksum = crc.value;
      await output.writeFrom(_dataDescriptor(checksum, compressedSize, size));
      entries.add(_ZipEntryMeta(name, checksum, compressedSize, size, offset, method, dosTime, dosDate));
    }
    if (cancelled) throw const ConversionCancelledException();
    final centralOffset = await output.position();
    for (final entry in entries) {
      final name = Uint8List.fromList(utf8.encode(entry.name));
      await output.writeFrom(_centralHeader(entry, name.length));
      await output.writeFrom(name);
    }
    final endOffset = await output.position();
    final centralSize = endOffset - centralOffset;
    if (centralOffset > 0xffffffff || centralSize > 0xffffffff) {
      throw StateError('ZIP64 archives over 4 GiB are not supported.');
    }
    await output.writeFrom(_endRecord(entries.length, centralSize, centralOffset));
    await output.flush();
    await output.close();
    output = null;
    send.send({'type': 'done', 'path': outputPath});
  } on ConversionCancelledException {
    await output?.close();
    final partial = File(outputPath);
    if (await partial.exists()) await partial.delete();
    send.send({'type': 'cancelled'});
  } catch (error) {
    await output?.close();
    final partial = File(outputPath);
    if (await partial.exists()) await partial.delete();
    send.send({'type': 'error', 'message': '$error'});
  } finally {
    cancellation.close();
  }
}

Stream<List<int>> _withCrc(Stream<List<int>> source, _Crc32 crc, void Function(int) onBytes) async* {
  await for (final chunk in source) {
    crc.add(chunk);
    onBytes(chunk.length);
    yield chunk;
  }
}

 (int, int) _dosDateTime(DateTime value) {
  final year = value.year.clamp(1980, 2107).toInt();
  final time = (value.hour << 11) | (value.minute << 5) | (value.second ~/ 2);
  final date = ((year - 1980) << 9) | (value.month << 5) | value.day;
  return (time, date);
}

Uint8List _localHeader(int nameLength, int time, int date, int method) {
  final data = ByteData(30);
  data.setUint32(0, 0x04034b50, Endian.little);
  data.setUint16(4, 20, Endian.little);
  data.setUint16(6, 0x0808, Endian.little); // UTF-8 names + trailing descriptor.
  data.setUint16(8, method, Endian.little);
  data.setUint16(10, time, Endian.little);
  data.setUint16(12, date, Endian.little);
  data.setUint16(26, nameLength, Endian.little);
  return data.buffer.asUint8List();
}

Uint8List _dataDescriptor(int crc, int compressed, int size) {
  final data = ByteData(16);
  data.setUint32(0, 0x08074b50, Endian.little);
  data.setUint32(4, crc, Endian.little);
  data.setUint32(8, compressed, Endian.little);
  data.setUint32(12, size, Endian.little);
  return data.buffer.asUint8List();
}

Uint8List _centralHeader(_ZipEntryMeta entry, int nameLength) {
  final data = ByteData(46);
  data.setUint32(0, 0x02014b50, Endian.little);
  data.setUint16(4, 20, Endian.little);
  data.setUint16(6, 20, Endian.little);
  data.setUint16(8, 0x0808, Endian.little);
  data.setUint16(10, entry.method, Endian.little);
  data.setUint16(12, entry.time, Endian.little);
  data.setUint16(14, entry.date, Endian.little);
  data.setUint32(16, entry.crc, Endian.little);
  data.setUint32(20, entry.compressed, Endian.little);
  data.setUint32(24, entry.size, Endian.little);
  data.setUint16(28, nameLength, Endian.little);
  data.setUint32(42, entry.offset, Endian.little);
  return data.buffer.asUint8List();
}

Uint8List _endRecord(int count, int directorySize, int directoryOffset) {
  final data = ByteData(22);
  data.setUint32(0, 0x06054b50, Endian.little);
  data.setUint16(8, count, Endian.little);
  data.setUint16(10, count, Endian.little);
  data.setUint32(12, directorySize, Endian.little);
  data.setUint32(16, directoryOffset, Endian.little);
  return data.buffer.asUint8List();
}

class _Crc32 {
  int _crc = 0xffffffff;
  static final List<int> _table = List<int>.generate(256, (i) {
    var value = i;
    for (var bit = 0; bit < 8; bit++) {
      value = (value & 1) != 0 ? 0xedb88320 ^ (value >>> 1) : value >>> 1;
    }
    return value;
  }, growable: false);

  void add(List<int> bytes) {
    for (final byte in bytes) {
      _crc = _table[(_crc ^ byte) & 0xff] ^ (_crc >>> 8);
    }
  }

  int get value => (_crc ^ 0xffffffff) & 0xffffffff;
}
