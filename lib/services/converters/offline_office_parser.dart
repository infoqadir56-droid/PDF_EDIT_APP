import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:xml/xml.dart';

const _expandedBudget = 100 * 1024 * 1024;
const _wordNamespace =
    'http://schemas.openxmlformats.org/wordprocessingml/2006/main';
const _relationshipNamespace =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';

/// Isolate entry point. It has no Flutter, dart:ui, or PDF renderer imports.
/// The arguments and return value contain only primitive serializable data.
Map<String, Object?> parseOfficeInWorker(Map<String, Object?> input) {
  final extension = input['extension']! as String;
  final bytes = (input['bytes']! as List).cast<int>();
  if (extension == 'rtf') {
    try {
      final source = latin1.decode(bytes, allowInvalid: true);
      if (!source.trimLeft().startsWith(r'{\rtf')) {
        throw const FormatException('RTF header missing');
      }
      if (RegExp(r'\\(?:passwordhash|readprot)').hasMatch(source)) {
        return <String, Object?>{'kind': 'error', 'code': 'OFFLINE_ENCRYPTED'};
      }
      final paragraphs = _parseRtf(source);
      if (paragraphs.isEmpty) throw const FormatException('RTF has no text');
      return <String, Object?>{'kind': 'rtf', 'paragraphs': paragraphs};
    } catch (_) {
      return <String, Object?>{'kind': 'error', 'code': 'OFFLINE_CORRUPT'};
    }
  }
  if (extension == 'docx') return _parseDocx(bytes);
  if (extension != 'xlsx') {
    return <String, Object?>{'kind': 'error', 'code': 'OFFLINE_UNSUPPORTED'};
  }
  try {
    // The ZIP central directory gives the expanded byte lengths. Check those
    // bounds before Excel's parser inflates the OOXML entries.
    final archive = ZipDecoder().decodeBytes(bytes);
    var expanded = 0;
    for (final entry in archive.files) {
      if (entry.isFile) expanded += entry.size;
      if (expanded > _expandedBudget) {
        return <String, Object?>{'kind': 'error', 'code': 'OFFLINE_TOO_LARGE'};
      }
    }
    final workbook = Excel.decodeBytes(bytes);
    final sheets = <Map<String, Object?>>[];
    for (final sheet in workbook.tables.values) {
      final rows = sheet.rows
          .map(
            (row) => row.map((cell) => cell?.value?.toString() ?? '').toList(),
          )
          .toList();
      sheets.add(<String, Object?>{'name': sheet.sheetName, 'rows': rows});
    }
    if (sheets.isEmpty) throw const FormatException('Workbook has no sheets');
    return <String, Object?>{'kind': 'xlsx', 'sheets': sheets};
  } catch (_) {
    return <String, Object?>{'kind': 'error', 'code': 'OFFLINE_CORRUPT'};
  }
}

Map<String, Object?> _parseDocx(List<int> bytes) {
  try {
    final archive = ZipDecoder().decodeBytes(bytes);
    var expanded = 0;
    final files = <String, ArchiveFile>{};
    for (final entry in archive.files) {
      if (!entry.isFile) continue;
      expanded += entry.size;
      if (expanded > _expandedBudget) {
        return <String, Object?>{'kind': 'error', 'code': 'OFFLINE_TOO_LARGE'};
      }
      files[entry.name.replaceAll('\\', '/')] = entry;
    }
    final documentFile = files['word/document.xml'];
    if (documentFile == null) throw const FormatException('DOCX body missing');
    final document = XmlDocument.parse(utf8.decode(_fileBytes(documentFile)));
    final relationships = <String, String>{};
    final relationshipFile = files['word/_rels/document.xml.rels'];
    if (relationshipFile != null) {
      final rels = XmlDocument.parse(utf8.decode(_fileBytes(relationshipFile)));
      for (final rel in rels.findAllElements('Relationship')) {
        final id = rel.getAttribute('Id');
        final target = rel.getAttribute('Target');
        if (id != null && target != null) relationships[id] = target;
      }
    }
    final bodies = document.findAllElements('body', namespace: _wordNamespace);
    if (bodies.isEmpty) throw const FormatException('DOCX body missing');
    final body = bodies.first;
    final blocks = <Map<String, Object?>>[];
    final imageBudget = _DocxImageBudget();
    for (final child in body.children.whereType<XmlElement>()) {
      if (child.name.localName == 'p' &&
          child.name.namespaceUri == _wordNamespace) {
        final paragraph = _docxParagraph(
          child,
          relationships,
          files,
          imageBudget,
        );
        final images = paragraph.remove('images') as List<Map<String, Object?>>;
        blocks.add(paragraph);
        for (final image in images) {
          blocks.add(<String, Object?>{
            'type': 'image',
            'bytes': (image['bytes'] as List).cast<int>(),
            'extension': image['extension'],
          });
        }
      } else if (child.name.localName == 'tbl' &&
          child.name.namespaceUri == _wordNamespace) {
        blocks.add(_docxTable(child));
      }
    }
    if (blocks.isEmpty) throw const FormatException('DOCX has no content');
    return <String, Object?>{
      'kind': 'docx',
      'blocks': blocks,
      'imagesSkipped': imageBudget.skipped,
    };
  } catch (_) {
    return <String, Object?>{'kind': 'error', 'code': 'OFFLINE_CORRUPT'};
  }
}

List<int> _fileBytes(ArchiveFile file) => file.content as List<int>;

Map<String, Object?> _docxParagraph(
  XmlElement paragraph,
  Map<String, String> relationships,
  Map<String, ArchiveFile> files,
  _DocxImageBudget imageBudget,
) {
  final properties = paragraph.getElement('pPr', namespace: _wordNamespace);
  final styleName =
      properties
          ?.getElement('pStyle', namespace: _wordNamespace)
          ?.getAttribute('val', namespace: _wordNamespace) ??
      '';
  final heading =
      int.tryParse(RegExp(r'[1-6]').firstMatch(styleName)?.group(0) ?? '') ?? 0;
  final isList =
      properties?.getElement('numPr', namespace: _wordNamespace) != null;
  final runs = <Map<String, Object?>>[];
  final images = <Map<String, Object?>>[];
  for (final run in paragraph.findAllElements('r', namespace: _wordNamespace)) {
    final runProperties = run.getElement('rPr', namespace: _wordNamespace);
    final text = run
        .findAllElements('t', namespace: _wordNamespace)
        .map((node) => node.innerText)
        .join();
    if (text.isNotEmpty) {
      runs.add(<String, Object?>{
        'text': text,
        'bold':
            runProperties?.getElement('b', namespace: _wordNamespace) != null,
        'italic':
            runProperties?.getElement('i', namespace: _wordNamespace) != null,
        'underline':
            runProperties?.getElement('u', namespace: _wordNamespace) != null,
      });
    }
    for (final blip in run.findAllElements('blip')) {
      final id = blip.getAttribute('embed', namespace: _relationshipNamespace);
      final target = id == null ? null : relationships[id];
      if (target == null) continue;
      final path = target.startsWith('/')
          ? target.substring(1)
          : 'word/$target';
      final normalized = _normalizeZipPath(path);
      final image = files[normalized];
      if (image == null) continue;
      imageBudget.count++;
      final extension = normalized.split('.').last.toLowerCase();
      final imageBytes = _fileBytes(image);
      if ((extension != 'png' && extension != 'jpg' && extension != 'jpeg') ||
          imageBudget.count > 20 ||
          imageBytes.length > 5 * 1024 * 1024 ||
          imageBudget.totalBytes + imageBytes.length > 20 * 1024 * 1024) {
        imageBudget.skipped = true;
        continue;
      }
      imageBudget.totalBytes += imageBytes.length;
      images.add(<String, Object?>{
        'bytes': imageBytes,
        'extension': extension,
      });
    }
  }
  final text = runs.map((run) => run['text'] as String).join();
  return <String, Object?>{
    'type': 'paragraph',
    'text': text,
    'runs': runs,
    'heading': heading,
    'list': isList,
    'rtl': RegExp(r'[\u0600-\u08FF]').hasMatch(text),
    'images': images,
  };
}

Map<String, Object?> _docxTable(XmlElement table) => <String, Object?>{
  'type': 'table',
  'rows': table
      .findAllElements('tr', namespace: _wordNamespace)
      .map(
        (row) => row
            .findAllElements('tc', namespace: _wordNamespace)
            .map(
              (cell) => cell
                  .findAllElements('p', namespace: _wordNamespace)
                  .map(
                    (p) => p
                        .findAllElements('t', namespace: _wordNamespace)
                        .map((t) => t.innerText)
                        .join(),
                  )
                  .join(' '),
            )
            .toList(),
      )
      .toList(),
};

class _DocxImageBudget {
  int count = 0;
  int totalBytes = 0;
  bool skipped = false;
}

String _normalizeZipPath(String path) {
  final segments = <String>[];
  for (final segment in path.split('/')) {
    if (segment == '..') {
      if (segments.isNotEmpty) segments.removeLast();
    } else if (segment.isNotEmpty && segment != '.') {
      segments.add(segment);
    }
  }
  return segments.join('/');
}

List<Map<String, Object?>> _parseRtf(String source) {
  var bold = false;
  var italic = false;
  var underline = false;
  var skipFallback = 0;
  final stack = <(bool, bool, bool)>[];
  final paragraphs = <Map<String, Object?>>[];
  final text = StringBuffer();
  void flush() {
    paragraphs.add(<String, Object?>{
      'text': text.toString(),
      'bold': bold,
      'italic': italic,
      'underline': underline,
    });
    text.clear();
  }

  for (var i = 0; i < source.length; i++) {
    final character = source[i];
    if (character == '{') {
      stack.add((bold, italic, underline));
      continue;
    }
    if (character == '}') {
      if (stack.isNotEmpty) {
        final style = stack.removeLast();
        bold = style.$1;
        italic = style.$2;
        underline = style.$3;
      }
      continue;
    }
    if (character != r'\') {
      if (skipFallback > 0) {
        skipFallback--;
      } else if (character != '\r' && character != '\n') {
        text.write(character);
      }
      continue;
    }
    if (++i >= source.length) break;
    final next = source[i];
    if (next == r'\' || next == '{' || next == '}') {
      text.write(next);
      continue;
    }
    if (next == "'") {
      if (i + 2 < source.length) {
        text.writeCharCode(
          int.tryParse(source.substring(i + 1, i + 3), radix: 16) ?? 0xFFFD,
        );
        i += 2;
      }
      continue;
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(next)) {
      if (next == '~') text.write(' ');
      continue;
    }
    final start = i;
    while (i < source.length && RegExp(r'[A-Za-z]').hasMatch(source[i])) {
      i++;
    }
    final word = source.substring(start, i);
    final parameterStart = i;
    if (i < source.length && source[i] == '-') i++;
    while (i < source.length && RegExp(r'\d').hasMatch(source[i])) {
      i++;
    }
    final parameter = int.tryParse(source.substring(parameterStart, i));
    if (i >= source.length || source[i] != ' ') i--;
    switch (word) {
      case 'b':
        if (text.toString().trim().isNotEmpty) flush();
        bold = parameter != 0;
      case 'i':
        if (text.toString().trim().isNotEmpty) flush();
        italic = parameter != 0;
      case 'ul':
        if (text.toString().trim().isNotEmpty) flush();
        underline = parameter != 0;
      case 'ulnone':
        if (text.toString().trim().isNotEmpty) flush();
        underline = false;
      case 'par':
      case 'line':
        flush();
      case 'tab':
        text.write('\t');
      case 'u':
        if (parameter != null) {
          text.writeCharCode(parameter < 0 ? parameter + 65536 : parameter);
          skipFallback = 1;
        }
      case 'uc':
        skipFallback = (parameter ?? 1).clamp(0, 8);
      case 'fonttbl':
      case 'colortbl':
      case 'stylesheet':
        var depth = 0;
        while (i + 1 < source.length) {
          i++;
          if (source[i] == '{') depth++;
          if (source[i] == '}') {
            if (depth == 0) break;
            depth--;
          }
        }
    }
  }
  flush();
  return paragraphs
      .where((paragraph) => (paragraph['text']! as String).trim().isNotEmpty)
      .toList();
}
