import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

class ZipEntryInfo {
  const ZipEntryInfo(this.name, this.size, this.compressedSize, this.method, this.localOffset, this.modified);
  final String name;
  final int size, compressedSize, method, localOffset;
  final DateTime modified;
}

String zipOutputName(String firstPath, {int suffix = 0}) {
  final name = _portableBasename(firstPath);
  final dot = name.lastIndexOf('.');
  final rawStem = dot > 0 ? name.substring(0, dot) : name;
  final stem = rawStem.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
  return '$stem${suffix == 0 ? '' : ' ($suffix)'}.zip';
}

List<String> uniqueZipEntryNames(Iterable<String> paths) {
  final used = <String>{};
  return paths.map((path) {
    final name = _portableBasename(path);
    if (used.add(name)) return name;
    final dot = name.lastIndexOf('.');
    final stem = dot > 0 ? name.substring(0, dot) : name;
    final extension = dot > 0 ? name.substring(dot) : '';
    var suffix = 1;
    var candidate = '$stem ($suffix)$extension';
    while (!used.add(candidate)) {
      suffix++;
      candidate = '$stem ($suffix)$extension';
    }
    return candidate;
  }).toList(growable: false);
}

String _portableBasename(String path) => path.split(RegExp(r'[/\\]')).last;

bool zipShouldStore(String name) => const {
  'jpg','jpeg','png','webp','gif','mp3','mp4','mkv','zip','rar','7z',
  'docx','xlsx','pptx','pdf',
}.contains(name.split('.').last.toLowerCase());

String zipEntryCountText(int count) => '$count ${count == 1 ? 'item' : 'items'}';

Future<void> cleanZipTempCache(String temporaryPath) async {
  final root = Directory('$temporaryPath${Platform.pathSeparator}paper_zip_extracts');
  if (await root.exists()) await root.delete(recursive: true);
}

Future<List<ZipEntryInfo>> readZipCatalog(String path) async {
  final file = await File(path).open();
  try {
    final length = await file.length();
    final tailLength = length < 65557 ? length : 65557;
    await file.setPosition(length - tailLength);
    final tail = await file.read(tailLength);
    final tailData = ByteData.sublistView(tail);
    var end = -1;
    for (var i = tail.length - 22; i >= 0; i--) {
      if (tailData.getUint32(i, Endian.little) == 0x06054b50) {
        end = i;
        break;
      }
    }
    if (end < 0) throw const FormatException('Invalid ZIP directory.');
    final count = tailData.getUint16(end + 10, Endian.little);
    final centralOffset = tailData.getUint32(end + 16, Endian.little);
    final result = <ZipEntryInfo>[];
    await file.setPosition(centralOffset);
    for (var i = 0; i < count; i++) {
      final header = await file.read(46);
      if (header.length != 46 || ByteData.sublistView(header).getUint32(0, Endian.little) != 0x02014b50) {
        throw const FormatException('Invalid ZIP entry.');
      }
      final data = ByteData.sublistView(header);
      final flags = data.getUint16(8, Endian.little);
      final method = data.getUint16(10, Endian.little);
      final time = data.getUint16(12, Endian.little);
      final date = data.getUint16(14, Endian.little);
      final compressed = data.getUint32(20, Endian.little);
      final size = data.getUint32(24, Endian.little);
      final nameLength = data.getUint16(28, Endian.little);
      final extraLength = data.getUint16(30, Endian.little);
      final commentLength = data.getUint16(32, Endian.little);
      final offset = data.getUint32(42, Endian.little);
      final nameBytes = await file.read(nameLength);
      final name = (flags & 0x0800) != 0
          ? utf8.decode(nameBytes, allowMalformed: true)
          : latin1.decode(nameBytes);
      await file.setPosition(await file.position() + extraLength + commentLength);
      if (!name.endsWith('/')) {
        final year = 1980 + ((date >> 9) & 0x7f);
        final month = (date >> 5) & 0x0f;
        final day = date & 0x1f;
        final hour = (time >> 11) & 0x1f;
        final minute = (time >> 5) & 0x3f;
        final second = (time & 0x1f) * 2;
        result.add(ZipEntryInfo(name, size, compressed, method, offset,
          DateTime(year, month.clamp(1, 12).toInt(), day.clamp(1, 31).toInt(), hour, minute, second)));
      }
    }
    return result;
  } finally {
    await file.close();
  }
}

Future<void> extractZipEntry(String archivePath, ZipEntryInfo entry, String outputPath) async {
  final handle = await File(archivePath).open();
  try {
    await handle.setPosition(entry.localOffset);
    final header = await handle.read(30);
    if (header.length != 30 || ByteData.sublistView(header).getUint32(0, Endian.little) != 0x04034b50) {
      throw const FormatException('Invalid ZIP entry header.');
    }
    final data = ByteData.sublistView(header);
    final nameLength = data.getUint16(26, Endian.little);
    final extraLength = data.getUint16(28, Endian.little);
    final dataStart = entry.localOffset + 30 + nameLength + extraLength;
    final compressedStream = File(archivePath).openRead(dataStart, dataStart + entry.compressedSize);
    final decoded = switch (entry.method) {
      0 => compressedStream,
      8 => ZLibCodec(raw: true).decoder.bind(compressedStream),
      _ => throw const FormatException('Unsupported ZIP compression method.'),
    };
    final output = await File(outputPath).open(mode: FileMode.write);
    try {
      await for (final chunk in decoded) {
        await output.writeFrom(chunk);
      }
      await output.flush();
    } finally {
      await output.close();
    }
  } finally {
    await handle.close();
  }
}
