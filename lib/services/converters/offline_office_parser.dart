import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:xml/xml.dart';

const _expandedBudget = 100 * 1024 * 1024;
const _wordNamespace =
    'http://schemas.openxmlformats.org/wordprocessingml/2006/main';
const _relationshipNamespace =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const _presentationNamespace =
    'http://schemas.openxmlformats.org/presentationml/2006/main';
const _drawingNamespace =
    'http://schemas.openxmlformats.org/drawingml/2006/main';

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
  if (extension == 'pptx') return _parsePptx(bytes);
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

Map<String, Object?> _parsePptx(List<int> bytes) {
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
    final presentationFile = files['ppt/presentation.xml'];
    final presentationRelsFile = files['ppt/_rels/presentation.xml.rels'];
    if (presentationFile == null || presentationRelsFile == null) {
      throw const FormatException('Presentation metadata missing');
    }
    final presentation = XmlDocument.parse(
      utf8.decode(_fileBytes(presentationFile)),
    );
    final presentationRels = XmlDocument.parse(
      utf8.decode(_fileBytes(presentationRelsFile)),
    );
    final slideTargets = <String, String>{};
    for (final relationship in presentationRels.findAllElements(
      'Relationship',
    )) {
      final id = relationship.getAttribute('Id');
      final target = relationship.getAttribute('Target');
      if (id != null && target != null) slideTargets[id] = target;
    }
    final sizes = presentation.findAllElements(
      'sldSz',
      namespace: _presentationNamespace,
    );
    if (sizes.isEmpty) throw const FormatException('Slide size missing');
    final widthEmu = int.tryParse(sizes.first.getAttribute('cx') ?? '') ?? 0;
    final heightEmu = int.tryParse(sizes.first.getAttribute('cy') ?? '') ?? 0;
    if (widthEmu <= 0 ||
        heightEmu <= 0 ||
        widthEmu > 131673600 ||
        heightEmu > 131673600) {
      throw const FormatException('Invalid slide size');
    }
    final slideIds = presentation.findAllElements(
      'sldId',
      namespace: _presentationNamespace,
    );
    final slides = <Map<String, Object?>>[];
    final imageBudget = _PptxImageBudget();
    for (final slideId in slideIds) {
      final relationshipId = slideId.getAttribute(
        'id',
        namespace: _relationshipNamespace,
      );
      final target = relationshipId == null
          ? null
          : slideTargets[relationshipId];
      if (target == null)
        throw const FormatException('Slide relationship missing');
      final slidePath = _normalizeZipPath(
        target.startsWith('/') ? target.substring(1) : 'ppt/$target',
      );
      final slideFile = files[slidePath];
      if (slideFile == null)
        throw const FormatException('Slide content missing');
      final slide = XmlDocument.parse(utf8.decode(_fileBytes(slideFile)));
      final slideRelsPath = _slideRelationshipsPath(slidePath);
      final relationships = <String, String>{};
      final slideRelsFile = files[slideRelsPath];
      if (slideRelsFile != null) {
        final slideRels = XmlDocument.parse(
          utf8.decode(_fileBytes(slideRelsFile)),
        );
        for (final relationship in slideRels.findAllElements('Relationship')) {
          final id = relationship.getAttribute('Id');
          final imageTarget = relationship.getAttribute('Target');
          if (id != null && imageTarget != null) {
            relationships[id] = imageTarget;
          }
        }
      }
      final shapeTrees = slide.findAllElements(
        'spTree',
        namespace: _presentationNamespace,
      );
      if (shapeTrees.isEmpty)
        throw const FormatException('Slide shapes missing');
      final blocks = <Map<String, Object?>>[];
      for (final shape in shapeTrees.first.children.whereType<XmlElement>()) {
        if (shape.name.namespaceUri != _presentationNamespace) continue;
        final bounds = _pptxBounds(shape);
        if (shape.name.local == 'sp') {
          final paragraphs = _pptxTextParagraphs(shape);
          if (paragraphs.isEmpty) continue;
          final placeholderType = _pptxPlaceholderType(shape);
          blocks.add(<String, Object?>{
            'type': 'text',
            'paragraphs': paragraphs,
            'title':
                placeholderType == 'title' || placeholderType == 'ctrTitle',
            ...bounds,
          });
        } else if (shape.name.local == 'graphicFrame') {
          final rows = _pptxTable(shape);
          if (rows.isNotEmpty) {
            blocks.add(<String, Object?>{
              'type': 'table',
              'rows': rows,
              ...bounds,
            });
          }
        } else if (shape.name.local == 'pic') {
          final image = _pptxImage(shape, relationships, files, imageBudget);
          if (image != null) blocks.add(<String, Object?>{...image, ...bounds});
        }
      }
      blocks.sort((left, right) {
        final top = (left['y'] as double).compareTo(right['y'] as double);
        return top == 0
            ? (left['x'] as double).compareTo(right['x'] as double)
            : top;
      });
      slides.add(<String, Object?>{'blocks': blocks});
    }
    if (slides.isEmpty)
      throw const FormatException('Presentation has no slides');
    return <String, Object?>{
      'kind': 'pptx',
      'width': widthEmu / 12700.0,
      'height': heightEmu / 12700.0,
      'slides': slides,
      'imagesSkipped': imageBudget.skipped,
    };
  } catch (_) {
    return <String, Object?>{'kind': 'error', 'code': 'OFFLINE_CORRUPT'};
  }
}

String _slideRelationshipsPath(String slidePath) {
  final separator = slidePath.lastIndexOf('/');
  return '${slidePath.substring(0, separator)}/_rels/'
      '${slidePath.substring(separator + 1)}.rels';
}

Map<String, double> _pptxBounds(XmlElement shape) {
  XmlElement? transform;
  for (final element in shape.findAllElements('*')) {
    if (element.name.local == 'xfrm') {
      transform = element;
      break;
    }
  }
  final transformNamespace = transform?.name.namespaceUri;
  final coordinateNamespace = transformNamespace == _presentationNamespace
      ? _presentationNamespace
      : _drawingNamespace;
  final offset = transform?.getElement('off', namespace: coordinateNamespace);
  final extent = transform?.getElement('ext', namespace: coordinateNamespace);
  double points(XmlElement? element, String attribute, double fallback) =>
      (double.tryParse(element?.getAttribute(attribute) ?? '') ?? fallback) /
      12700.0;
  return <String, double>{
    'x': points(offset, 'x', 457200),
    'y': points(offset, 'y', 457200),
    'width': points(extent, 'cx', 3657600),
    'height': points(extent, 'cy', 457200),
  };
}

String? _pptxPlaceholderType(XmlElement shape) {
  for (final placeholder in shape.findAllElements(
    'ph',
    namespace: _presentationNamespace,
  )) {
    return placeholder.getAttribute('type') ?? 'obj';
  }
  return null;
}

List<Map<String, Object?>> _pptxTextParagraphs(XmlElement shape) {
  final bodies = shape.findAllElements(
    'txBody',
    namespace: _presentationNamespace,
  );
  if (bodies.isEmpty) return <Map<String, Object?>>[];
  final paragraphs = <Map<String, Object?>>[];
  for (final paragraph in bodies.first.findAllElements(
    'p',
    namespace: _drawingNamespace,
  )) {
    final text = paragraph
        .findAllElements('t', namespace: _drawingNamespace)
        .map((node) => node.innerText)
        .join();
    if (text.isEmpty) continue;
    final properties = paragraph.getElement(
      'pPr',
      namespace: _drawingNamespace,
    );
    final bullet =
        properties?.children.whereType<XmlElement>().any(
          (child) =>
              child.name.local == 'buChar' || child.name.local == 'buAutoNum',
        ) ??
        false;
    var bold = false;
    var italic = false;
    var underline = false;
    for (final run in paragraph.findAllElements(
      'r',
      namespace: _drawingNamespace,
    )) {
      final style = run.getElement('rPr', namespace: _drawingNamespace);
      bold |=
          style?.getAttribute('b') == '1' || style?.getAttribute('b') == 'true';
      italic |=
          style?.getAttribute('i') == '1' || style?.getAttribute('i') == 'true';
      underline |=
          style?.getAttribute('u') != null &&
          style?.getAttribute('u') != 'none';
    }
    paragraphs.add(<String, Object?>{
      'text': text,
      'bullet': bullet,
      'bold': bold,
      'italic': italic,
      'underline': underline,
      'rtl':
          properties?.getAttribute('rtl') == '1' ||
          RegExp(r'[\u0600-\u08FF]').hasMatch(text),
    });
  }
  return paragraphs;
}

List<List<String>> _pptxTable(XmlElement shape) {
  final tables = shape.findAllElements('tbl', namespace: _drawingNamespace);
  if (tables.isEmpty) return <List<String>>[];
  return tables.first
      .findAllElements('tr', namespace: _drawingNamespace)
      .map(
        (row) => row
            .findAllElements('tc', namespace: _drawingNamespace)
            .map(
              (cell) => cell
                  .findAllElements('t', namespace: _drawingNamespace)
                  .map((node) => node.innerText)
                  .join(' '),
            )
            .toList(),
      )
      .toList();
}

Map<String, Object?>? _pptxImage(
  XmlElement shape,
  Map<String, String> relationships,
  Map<String, ArchiveFile> files,
  _PptxImageBudget budget,
) {
  final blips = shape.findAllElements('blip', namespace: _drawingNamespace);
  if (blips.isEmpty) return null;
  final id = blips.first.getAttribute(
    'embed',
    namespace: _relationshipNamespace,
  );
  final target = id == null ? null : relationships[id];
  if (target == null) return null;
  final separator = target.startsWith('/') ? '' : 'ppt/slides/';
  final imagePath = _normalizeZipPath('$separator$target');
  final image = files[imagePath];
  if (image == null) return null;
  budget.count++;
  final extension = imagePath.split('.').last.toLowerCase();
  final imageBytes = _fileBytes(image);
  if ((extension != 'png' && extension != 'jpg' && extension != 'jpeg') ||
      budget.count > 20 ||
      imageBytes.length > 5 * 1024 * 1024 ||
      budget.totalBytes + imageBytes.length > 20 * 1024 * 1024) {
    budget.skipped = true;
    return null;
  }
  budget.totalBytes += imageBytes.length;
  return <String, Object?>{
    'type': 'image',
    'bytes': imageBytes,
    'extension': extension,
  };
}

class _PptxImageBudget {
  int count = 0;
  int totalBytes = 0;
  bool skipped = false;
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
      if (child.name.local == 'p' &&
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
      } else if (child.name.local == 'tbl' &&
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

bool _hasFlag(XmlElement? properties, String localName) {
  if (properties == null) return false;
  for (final child in properties.children.whereType<XmlElement>()) {
    if (child.name.local == localName) {
      final val =
          child.getAttribute('val', namespace: _wordNamespace) ??
          child.getAttribute('w:val') ??
          child.getAttribute('val');
      return val != 'false' && val != '0';
    }
  }
  return false;
}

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
        'bold': _hasFlag(runProperties, 'b'),
        'italic': _hasFlag(runProperties, 'i'),
        'underline': _hasFlag(runProperties, 'u'),
      });
    }
    for (final blip in run.findAllElements(
      'blip',
      namespace: 'http://schemas.openxmlformats.org/drawingml/2006/main',
    )) {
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
