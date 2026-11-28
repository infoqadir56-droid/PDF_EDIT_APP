import 'dart:io';

import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Applies edits directly to the selected PDF and keeps an in-memory undo stack.
class PdfEditingController {
  PdfEditingController._();

  static final Map<String, List<List<int>>> _undo = {};
  static Future<List<EditablePdfObject>> existingTextBlocks(String path, int pageNumber) async {
    final doc = PdfDocument(inputBytes: await File(path).readAsBytes());
    try {
      final page = _page(doc, pageNumber);
      final lines = PdfTextExtractor(doc).extractTextLines(startPageIndex: pageNumber - 1, endPageIndex: pageNumber - 1)..sort((a,b)=>a.bounds.top.compareTo(b.bounds.top));
      final blocks=<EditablePdfObject>[];
      for(final line in lines) {
        if(line.wordCollection.isEmpty) continue;
        final text=line.wordCollection.map((w)=>w.text).join(' ');
        final rect=line.wordCollection.map((w)=>w.bounds).reduce((a,b)=>a.expandToInclude(b));
        if(blocks.isNotEmpty && (rect.top-blocks.last.bounds.bottom).abs()<line.fontSize*1.8 && rect.left-blocks.last.bounds.left<line.fontSize*2) {
          final prev=blocks.removeLast();
          blocks.add(EditablePdfObject(id:prev.id,type:'existingText',text:'${prev.text} $text',bounds:prev.bounds.expandToInclude(rect),pageSize:Size(page.getClientSize().width,page.getClientSize().height)));
        } else { blocks.add(EditablePdfObject(id:'pdftext-${blocks.length}',type:'existingText',text:text,bounds:rect,pageSize:Size(page.getClientSize().width,page.getClientSize().height))); }
      }
      return blocks;
    } finally { doc.dispose(); }
  }

  static Future<void> removeTextBlock(String path,int pageNumber,EditablePdfObject block) => _edit(path,(doc) {
    final page=_page(doc,pageNumber); page.graphics.drawRectangle(brush:PdfBrushes.white,bounds:block.bounds.inflate(1));
  });
  static final Map<String, ({Size pageSize, List<PdfTextSpan> spans})>
  _textCache = {};

  static Future<Size> pageSize(String path, int pageNumber) async {
    final document = PdfDocument(inputBytes: await File(path).readAsBytes());
    try {
      final size = _page(document, pageNumber).getClientSize();
      return Size(size.width, size.height);
    } finally {
      document.dispose();
    }
  }

  static Future<List<EditablePdfObject>> editableObjects(
    String path,
    int pageNumber,
  ) async {
    final document = PdfDocument(inputBytes: await File(path).readAsBytes());
    try {
      final page = _page(document, pageNumber);
      final size = page.getClientSize();
      return [
        for (var index = 0; index < page.annotations.count; index++)
          if (_editableType(page.annotations[index].subject) case final type?)
            EditablePdfObject(
              id: page.annotations[index].author,
              type: type,
              text: type == 'text' ? page.annotations[index].text : '',
              bounds: page.annotations[index].bounds,
              pageSize: Size(size.width, size.height),
            ),
      ];
    } finally {
      document.dispose();
    }
  }

  static Future<PdfTextSelection> selectText(
    String path,
    int pageNumber,
    List<Offset> viewportPoints,
    Size renderedPageSize,
  ) async {
    final cacheKey = '$path#$pageNumber';
    var cached = _textCache[cacheKey];
    if (cached == null) {
      final document = PdfDocument(inputBytes: await File(path).readAsBytes());
      try {
        final size = _page(document, pageNumber).getClientSize();
        cached = (
          pageSize: Size(size.width, size.height),
          spans: _textSpans(document, pageNumber),
        );
        _textCache[cacheKey] = cached;
      } finally {
        document.dispose();
      }
    }
    final pageSize = cached.pageSize;
    final spans = cached.spans;
    {
      if (spans.isEmpty || viewportPoints.isEmpty) {
        return const PdfTextSelection.empty();
      }
      final scaleX = pageSize.width / renderedPageSize.width;
      final scaleY = pageSize.height / renderedPageSize.height;
      final points = viewportPoints
          .map((point) => Offset(point.dx * scaleX, point.dy * scaleY))
          .toList();
      final start = _nearestSpan(spans, points.first);
      final end = _nearestSpan(spans, points.last);
      final first = start < end ? start : end;
      final last = start > end ? start : end;
      final selected = spans.sublist(first, last + 1);
      final rects = <Rect>[];
      var previousLine = -1;
      for (final span in selected) {
        if (span.line != previousLine) {
          rects.add(span.bounds);
          previousLine = span.line;
        } else {
          rects[rects.length - 1] = rects.last.expandToInclude(span.bounds);
        }
      }
      return PdfTextSelection(_selectionText(selected), rects);
    }
  }

  static List<PdfTextSpan> _textSpans(PdfDocument document, int pageNumber) {
    final lines = PdfTextExtractor(document).extractTextLines(
      startPageIndex: pageNumber - 1,
      endPageIndex: pageNumber - 1,
    )..sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
    final result = <PdfTextSpan>[];
    for (var lineIndex = 0; lineIndex < lines.length; lineIndex++) {
      final words = [...lines[lineIndex].wordCollection]
        ..sort((a, b) => a.bounds.left.compareTo(b.bounds.left));
      for (final word in words) {
        result.add(PdfTextSpan(word.text, word.bounds, lineIndex));
      }
    }
    return result;
  }

  static int _nearestSpan(List<PdfTextSpan> spans, Offset point) {
    var best = 0;
    var distance = double.infinity;
    for (var i = 0; i < spans.length; i++) {
      final rect = spans[i].bounds;
      final dx = point.dx < rect.left
          ? rect.left - point.dx
          : point.dx > rect.right
          ? point.dx - rect.right
          : 0.0;
      final dy = point.dy < rect.top
          ? rect.top - point.dy
          : point.dy > rect.bottom
          ? point.dy - rect.bottom
          : 0.0;
      final candidate = dx * dx + dy * dy;
      if (candidate < distance) {
        distance = candidate;
        best = i;
      }
    }
    return best;
  }

  static String _selectionText(List<PdfTextSpan> spans) {
    final buffer = StringBuffer();
    var line = -1;
    for (final span in spans) {
      if (line >= 0) buffer.write(line == span.line ? ' ' : '\n');
      buffer.write(span.text);
      line = span.line;
    }
    return buffer.toString();
  }

  static String? _editableType(String? subject) {
    if (subject == 'pdfedit:text') return 'text';
    if (subject == 'pdfedit:image') return 'image';
    if (subject == 'pdfedit:comment') return 'comment';
    if (subject == 'pdfedit:shape') return 'shape';
    if (subject == 'pdfedit:fillsign') return 'fillsign';
    return null;
  }

  static Future<void> addTextAt(
    String path,
    int pageNumber,
    String text,
    String id,
    Offset pagePoint,
  ) => _edit(path, (document) {
    final page = _page(document, pageNumber);
    final pageSize = page.getClientSize();
    const fontSize = 16.0;
    const padding = 6.0;
    final measured = PdfStandardFont(
      PdfFontFamily.helvetica,
      fontSize,
    ).measureString(text);
    final width = (measured.width + padding * 2)
        .clamp(24.0, pageSize.width)
        .toDouble();
    final height = (measured.height + padding * 2)
        .clamp(24.0, pageSize.height)
        .toDouble();
    final bounds = Rect.fromLTWH(
      pagePoint.dx.clamp(0.0, pageSize.width - width),
      pagePoint.dy.clamp(0.0, pageSize.height - height),
      width,
      height,
    );
    final annotation = PdfRectangleAnnotation(
      bounds,
      text,
      subject: 'pdfedit:text',
      author: id,
      color: PdfColor(255, 255, 255, 0),
      innerColor: PdfColor(255, 255, 255, 0),
      border: PdfAnnotationBorder(0),
      setAppearance: true,
    );
    page.annotations.add(annotation);
    _drawEditableText(annotation, text, fontSize: fontSize);
  });

  static Future<void> addFillSignObject(String path, int pageNumber, String id,
      String value, Offset center) => _edit(path, (document) {
    final page = _page(document, pageNumber);
    final pageSize = page.getClientSize();
    final isStamp = value.startsWith('stamp:');
    final label = isStamp ? value.substring(6) : value;
    final size = isStamp ? const Size(132, 32) : const Size(38, 38);
    final left = (center.dx - size.width / 2).clamp(0.0, pageSize.width - size.width).toDouble();
    final top = (center.dy - size.height / 2).clamp(0.0, pageSize.height - size.height).toDouble();
    final bounds = Rect.fromLTWH(left, top, size.width, size.height);
    final annotation = PdfRectangleAnnotation(bounds, label,
      subject: 'pdfedit:fillsign', author: id,
      color: PdfColor(255,255,255,0), innerColor: PdfColor(255,255,255,0),
      border: PdfAnnotationBorder(0), setAppearance: true);
    page.annotations.add(annotation);
    final appearance = PdfTemplate(bounds.width, bounds.height);
    final g = appearance.graphics!;
    if (label == '✓' || label == '✕') {
      final col = label == '✓' ? PdfColor(40,150,75) : PdfColor(220,45,45);
      final pen = PdfPen(col, width: 4);
      if (label == '✓') {
        g.drawLine(pen, const Offset(4,20), const Offset(14,30));
        g.drawLine(pen, const Offset(14,30), const Offset(34,6));
      } else {
        g.drawLine(pen, const Offset(6,6), const Offset(32,32));
        g.drawLine(pen, const Offset(6,32), const Offset(32,6));
      }
    } else {
      final normalized = label.toUpperCase();
      final colors = (normalized == 'APPROVED' || normalized == 'COMPLETED')
          ? (PdfColor(82,205,104), PdfColor(255,255,255))
          : normalized == 'CONFIDENTIAL' ? (PdfColor(255,165,0), PdfColor(255,255,255))
          : normalized == 'CONFIRMED' ? (PdfColor(157,76,236), PdfColor(255,255,255))
          : (PdfColor(228,67,75), PdfColor(255,255,255));
      g.drawRectangle(brush: PdfSolidBrush(colors.$1), bounds: Rect.fromLTWH(0,0,bounds.width,bounds.height));
      g.drawString(label.toUpperCase(), PdfStandardFont(PdfFontFamily.helvetica, 10, style: PdfFontStyle.bold),
        brush: PdfSolidBrush(colors.$2), bounds: Rect.fromLTWH(2,0,bounds.width-4,bounds.height),
        format: PdfStringFormat(alignment: PdfTextAlignment.center, lineAlignment: PdfVerticalAlignment.middle));
    }
    annotation.appearance.normal = appearance;
  });

  static void _drawEditableText(
    PdfRectangleAnnotation annotation,
    String text, {
    double fontSize = 16,
  }) {
    final appearance = PdfTemplate(
      annotation.bounds.width,
      annotation.bounds.height,
    );
    appearance.graphics!.drawString(
      text,
      PdfStandardFont(PdfFontFamily.helvetica, fontSize),
      brush: PdfBrushes.black,
      bounds: Rect.fromLTWH(
        6,
        6,
        annotation.bounds.width - 12,
        annotation.bounds.height - 12,
      ),
    );
    annotation.appearance.normal = appearance;
  }

  static Future<void> addImageAt(
    String path,
    int pageNumber,
    String imagePath,
    String id,
    Offset pagePoint,
  ) => _edit(path, (document) {
    final page = _page(document, pageNumber);
    final image = PdfBitmap(File(imagePath).readAsBytesSync());
    final scale = <double>[
      1,
      220 / image.width,
      180 / image.height,
    ].reduce((smallest, value) => smallest < value ? smallest : value);
    final width = image.width * scale;
    final height = image.height * scale;
    final pageSize = page.getClientSize();
    final bounds = Rect.fromLTWH(
      pagePoint.dx.clamp(0.0, pageSize.width - 20),
      pagePoint.dy.clamp(0.0, pageSize.height - 20),
      width.clamp(20.0, pageSize.width),
      height.clamp(20.0, pageSize.height),
    );
    final annotation = PdfRectangleAnnotation(
      bounds,
      '',
      subject: 'pdfedit:image',
      author: id,
      color: PdfColor(255, 255, 255, 0),
      innerColor: PdfColor(255, 255, 255, 0),
      border: PdfAnnotationBorder(0),
      setAppearance: true,
    );
    page.annotations.add(annotation);
    final appearance = PdfTemplate(bounds.width, bounds.height);
    appearance.graphics!.drawImage(
      image,
      Rect.fromLTWH(0, 0, bounds.width, bounds.height),
    );
    annotation.appearance.normal = appearance;
  });

  static Future<void> updateEditableObject(
    String path,
    int pageNumber,
    String id,
    Rect bounds, {
    String? text,
  }) => _edit(path, (document) {
    final page = _page(document, pageNumber);
    for (var index = 0; index < page.annotations.count; index++) {
      final annotation = page.annotations[index];
      if (annotation.author != id ||
          _editableType(annotation.subject) == null) {
        continue;
      }
      annotation.bounds = bounds;
      annotation.modifiedDate = DateTime.now();
      if (text != null &&
          (annotation.subject == 'pdfedit:text' ||
              annotation.subject == 'pdfedit:comment')) {
        annotation.text = text;
        if (annotation.subject == 'pdfedit:text') {
          const padding = 6.0;
          final measured = PdfStandardFont(
            PdfFontFamily.helvetica,
            16,
          ).measureString(text);
          final size = page.getClientSize();
          final width = (measured.width + padding * 2)
              .clamp(24.0, size.width - bounds.left)
              .toDouble();
          final height = (measured.height + padding * 2)
              .clamp(24.0, size.height - bounds.top)
              .toDouble();
          annotation.bounds = Rect.fromLTWH(
            bounds.left,
            bounds.top,
            width,
            height,
          );
        }
        _drawEditableText(
          annotation as PdfRectangleAnnotation,
          text,
          fontSize: annotation.subject == 'pdfedit:comment' ? 11 : 16,
        );
      }
      return;
    }
  });

  static Future<void> deleteEditableObject(
    String path,
    int pageNumber,
    String id,
  ) => _edit(path, (document) {
    final page = _page(document, pageNumber);
    for (var index = page.annotations.count - 1; index >= 0; index--) {
      final annotation = page.annotations[index];
      if (annotation.author == id &&
          _editableType(annotation.subject) != null) {
        page.annotations.remove(annotation);
      }
    }
  });

  /// Applies a user gesture captured in the rendered PDF page's coordinates.
  static Future<void> applyAnnotationGesture(
    String path,
    int pageNumber,
    String tool,
    List<Offset> viewportPoints,
    Size renderedPageSize,
    Color color, {
    String? text,
    String? objectId,
  }) => _edit(path, (document) {
    if (viewportPoints.isEmpty) return;
    final page = _page(document, pageNumber);
    final pageSize = page.getClientSize();
    final scaleX = pageSize.width / renderedPageSize.width;
    final scaleY = pageSize.height / renderedPageSize.height;
    final points = viewportPoints.map((point) {
      return Offset(
        (point.dx * scaleX).clamp(0.0, pageSize.width),
        (point.dy * scaleY).clamp(0.0, pageSize.height),
      );
    }).toList();
    if (points.isEmpty) return;
    final first = points.first;
    final argb = color.toARGB32();
    final red = (argb >> 16) & 0xFF;
    final green = (argb >> 8) & 0xFF;
    final blue = argb & 0xFF;
    final pdfColor = PdfColor(red, green, blue);
    final left = points
        .map((point) => point.dx)
        .reduce((a, b) => a < b ? a : b);
    final right = points
        .map((point) => point.dx)
        .reduce((a, b) => a > b ? a : b);
    final topEdge = points
        .map((point) => point.dy)
        .reduce((a, b) => a < b ? a : b);
    final bottom = points
        .map((point) => point.dy)
        .reduce((a, b) => a > b ? a : b);

    switch (tool) {
      case 'Highlight' || 'Underline' || 'Strikethrough':
        final selection = _selectTextFromDocument(document, pageNumber, points);
        final markupBounds = selection.bounds.isEmpty
            ? <Rect>[
                Rect.fromLTRB(
                  left,
                  topEdge,
                  right > left ? right : left + 72,
                  bottom > topEdge ? bottom : topEdge + 14,
                ),
              ]
            : selection.bounds;
        final selectedText = selection.text;
        final type = switch (tool) {
          'Underline' => PdfTextMarkupAnnotationType.underline,
          'Strikethrough' => PdfTextMarkupAnnotationType.strikethrough,
          _ => PdfTextMarkupAnnotationType.highlight,
        };
        page.annotations.add(
          PdfTextMarkupAnnotation(
            markupBounds.first,
            selectedText.isEmpty ? (text ?? tool) : selectedText,
            pdfColor,
            opacity: tool == 'Highlight' ? .42 : 1,
            setAppearance: true,
            boundsCollection: markupBounds,
            textMarkupAnnotationType: type,
          ),
        );
      case 'Pen' || 'Pencil' || 'Eraser':
        final erase = tool == 'Eraser';
        if (erase) {
          for (final point in points) {
            final area = Rect.fromCircle(center: point, radius: 13);
            for (var index = page.annotations.count - 1; index >= 0; index--) {
              final annotation = page.annotations[index];
              if (annotation.text == 'pdfedit-ink' &&
                  annotation.bounds.overlaps(area)) {
                page.annotations.remove(annotation);
              }
            }
          }
        } else {
          final width = tool == 'Pencil' ? 1.2 : 2.6;
          final segments = points.length == 1
              ? <(Offset, Offset)>[(first, first + const Offset(1, 1))]
              : <(Offset, Offset)>[
                  for (var i = 0; i < points.length - 1; i++)
                    (points[i], points[i + 1]),
                ];
          for (final (start, end) in segments) {
            // PdfLineAnnotation endpoints use a bottom-left origin while
            // the viewer gesture coordinates start at the top-left.
            final pdfStart = Offset(start.dx, pageSize.height - start.dy);
            final pdfEnd = Offset(end.dx, pageSize.height - end.dy);
            page.annotations.add(
              PdfLineAnnotation(
                [
                  pdfStart.dx.round(),
                  pdfStart.dy.round(),
                  pdfEnd.dx.round(),
                  pdfEnd.dy.round(),
                ],
                'pdfedit-ink',
                color: pdfColor,
                opacity: 1,
                border: PdfAnnotationBorder(width),
                setAppearance: true,
                lineIntent: PdfLineIntent.lineDimension,
              ),
            );
          }
        }
      case 'Shape':
        final bounds = Rect.fromLTRB(
          left,
          topEdge,
          right > left ? right : left + 80,
          bottom > topEdge ? bottom : topEdge + 50,
        );
        final shape = PdfRectangleAnnotation(
          bounds,
          'pdfedit-shape',
          author: objectId,
          subject: 'pdfedit:shape',
          color: pdfColor,
          innerColor: PdfColor(red, green, blue, 90),
          border: PdfAnnotationBorder(1.5),
          setAppearance: true,
        );
        page.annotations.add(shape);
      case 'Comment':
        final note = text ?? '';
        final origin = Offset(
          first.dx.clamp(0.0, pageSize.width - 48).toDouble(),
          first.dy.clamp(0.0, pageSize.height - 30).toDouble(),
        );
        final maxWidth = pageSize.width - origin.dx;
        final longestLine = note
            .split('\n')
            .fold<int>(
              0,
              (width, line) => line.length > width ? line.length : width,
            );
        final width = (longestLine * 6.8 + 18).clamp(48.0, maxWidth).toDouble();
        final charsPerLine = ((width - 12) / 6.5)
            .floor()
            .clamp(1, 10000)
            .toInt();
        final lineCount = note
            .split('\n')
            .fold<int>(
              0,
              (count, line) =>
                  count +
                  (line.length / charsPerLine).ceil().clamp(1, 10000).toInt(),
            );
        final height = (lineCount * 15.0 + 12)
            .clamp(30.0, pageSize.height - origin.dy)
            .toDouble();
        final bounds = Rect.fromLTWH(origin.dx, origin.dy, width, height);
        final comment = PdfRectangleAnnotation(
          bounds,
          note,
          author: objectId,
          subject: 'pdfedit:comment',
          color: pdfColor,
          innerColor: pdfColor,
          border: PdfAnnotationBorder(0),
          setAppearance: true,
        );
        page.annotations.add(comment);
        final appearance = PdfTemplate(bounds.width, bounds.height);
        appearance.graphics!.drawString(
          note,
          PdfStandardFont(PdfFontFamily.helvetica, 11),
          brush: PdfBrushes.black,
          bounds: Rect.fromLTWH(6, 6, bounds.width - 12, bounds.height - 12),
        );
        comment.appearance.normal = appearance;
      case 'Add Text':
        page.graphics.drawString(
          text ?? '',
          PdfStandardFont(PdfFontFamily.helvetica, 16),
          brush: PdfSolidBrush(pdfColor),
          bounds: Rect.fromLTWH(
            first.dx,
            first.dy,
            pageSize.width - first.dx - 20,
            48,
          ),
        );
    }
  });

  static PdfTextSelection _selectTextFromDocument(
    PdfDocument document,
    int pageNumber,
    List<Offset> pdfPoints,
  ) {
    final spans = _textSpans(document, pageNumber);
    if (spans.isEmpty || pdfPoints.isEmpty)
      return const PdfTextSelection.empty();
    final start = _nearestSpan(spans, pdfPoints.first);
    final end = _nearestSpan(spans, pdfPoints.last);
    final first = start < end ? start : end;
    final last = start > end ? start : end;
    final selected = spans.sublist(first, last + 1);
    final rects = <Rect>[];
    var previousLine = -1;
    for (final span in selected) {
      if (span.line != previousLine) {
        rects.add(span.bounds);
        previousLine = span.line;
      } else {
        rects[rects.length - 1] = rects.last.expandToInclude(span.bounds);
      }
    }
    return PdfTextSelection(_selectionText(selected), rects);
  }

  static bool _gestureTouchesBounds(List<Offset> points, Rect bounds) {
    if (points.length == 1) return bounds.contains(points.single);
    for (var segment = 0; segment < points.length - 1; segment++) {
      final start = points[segment];
      final end = points[segment + 1];
      final distance = (end - start).distance;
      final steps = (distance / 4).ceil().clamp(1, 500);
      for (var step = 0; step <= steps; step++) {
        final point = Offset.lerp(start, end, step / steps)!;
        if (bounds.contains(point)) return true;
      }
    }
    return false;
  }

  static Future<void> addText(String path, int pageNumber, String text) =>
      _edit(path, (document) {
        final page = _page(document, pageNumber);
        final size = page.getClientSize();
        final font = PdfStandardFont(PdfFontFamily.helvetica, 16);
        page.graphics.drawString(
          text,
          font,
          brush: PdfBrushes.black,
          bounds: Rect.fromLTWH(36, 48, size.width - 72, 42),
        );
      });

  static Future<void> addImage(String path, int pageNumber, String imagePath) =>
      _edit(path, (document) {
        final page = _page(document, pageNumber);
        final image = PdfBitmap(File(imagePath).readAsBytesSync());
        final scale = <double>[
          1,
          220 / image.width,
          180 / image.height,
        ].reduce((smallest, value) => smallest < value ? smallest : value);
        final double width = image.width * scale;
        final double height = image.height * scale;
        page.graphics.drawImage(image, Rect.fromLTWH(36, 96, width, height));
      });

  static Future<void> addMarkup(String path, int pageNumber, String kind) =>
      _edit(path, (document) {
        final page = _page(document, pageNumber);
        final size = page.getClientSize();
        final bounds = Rect.fromLTWH(
          36,
          (size.height * .52).clamp(36.0, size.height - 48),
          size.width - 72,
          18,
        );
        final type = switch (kind) {
          'Underline' => PdfTextMarkupAnnotationType.underline,
          'Strikethrough' => PdfTextMarkupAnnotationType.strikethrough,
          _ => PdfTextMarkupAnnotationType.highlight,
        };
        final color = switch (kind) {
          'Underline' => PdfColor(45, 135, 80),
          'Strikethrough' => PdfColor(225, 65, 65),
          _ => PdfColor(255, 225, 40),
        };
        page.annotations.add(
          PdfTextMarkupAnnotation(
            bounds,
            'Added $kind',
            color,
            textMarkupAnnotationType: type,
            setAppearance: true,
          ),
        );
      });

  static Future<void> addMark(String path, int pageNumber, String mark) =>
      _edit(path, (document) {
        final page = _page(document, pageNumber);
        final size = page.getClientSize();
        final color = mark == '✕'
            ? PdfColor(220, 45, 45)
            : PdfColor(40, 150, 75);
        final pen = PdfPen(color, width: 5);
        final center = Offset(size.width - 52, 70);
        if (mark == '✕') {
          page.graphics.drawLine(
            pen,
            center + const Offset(-13, -13),
            center + const Offset(13, 13),
          );
          page.graphics.drawLine(
            pen,
            center + const Offset(-13, 13),
            center + const Offset(13, -13),
          );
        } else {
          page.graphics.drawLine(
            pen,
            center + const Offset(-14, 0),
            center + const Offset(-3, 12),
          );
          page.graphics.drawLine(
            pen,
            center + const Offset(-3, 12),
            center + const Offset(17, -14),
          );
        }
      });

  static Future<void> addStamp(String path, int pageNumber, String label) =>
      _edit(path, (document) {
        final page = _page(document, pageNumber);
        final size = page.getClientSize();
        final color = label.toUpperCase().contains('NOT')
            ? PdfColor(220, 45, 45)
            : PdfColor(45, 145, 85);
        final rect = Rect.fromLTWH(size.width - 170, 115, 145, 34);
        page.graphics.drawRectangle(pen: PdfPen(color, width: 2), bounds: rect);
        page.graphics.drawString(
          label.toUpperCase(),
          PdfStandardFont(
            PdfFontFamily.helvetica,
            12,
            style: PdfFontStyle.bold,
          ),
          brush: PdfSolidBrush(color),
          bounds: rect,
          format: PdfStringFormat(
            alignment: PdfTextAlignment.center,
            lineAlignment: PdfVerticalAlignment.middle,
          ),
        );
      });

  static Future<void> addComment(String path, int pageNumber, String text) =>
      _edit(path, (document) {
        final page = _page(document, pageNumber);
        final size = page.getClientSize();
        final bounds = Rect.fromLTWH(
          36,
          size.height * .62,
          size.width - 72,
          46,
        );
        page.graphics.drawRectangle(
          brush: PdfSolidBrush(PdfColor(255, 249, 196)),
          pen: PdfPen(PdfColor(230, 190, 40)),
          bounds: bounds,
        );
        page.graphics.drawString(
          text,
          PdfStandardFont(PdfFontFamily.helvetica, 11),
          brush: PdfBrushes.black,
          bounds: bounds.deflate(6),
        );
      });

  static Future<void> whiteout(String path, int pageNumber) =>
      _edit(path, (document) {
        final page = _page(document, pageNumber);
        final size = page.getClientSize();
        page.graphics.drawRectangle(
          brush: PdfBrushes.white,
          bounds: Rect.fromLTWH(36, size.height * .52, size.width - 72, 28),
        );
      });

  static Future<void> drawStroke(
    String path,
    int pageNumber,
    List<Offset> points, {
    bool pencil = false,
  }) => _edit(path, (document) {
    if (points.length < 2) throw StateError('Draw a line before saving.');
    final page = _page(document, pageNumber);
    final size = page.getClientSize();
    final color = pencil ? PdfColor(90, 110, 145) : PdfColor(35, 75, 145);
    final pen = PdfPen(color, width: pencil ? 1.3 : 2.5);
    final left = size.width * .08, top = size.height * .38;
    final drawWidth = size.width * .84, drawHeight = size.height * .3;
    Offset mapPoint(Offset point) =>
        Offset(left + point.dx * drawWidth, top + point.dy * drawHeight);
    for (var i = 0; i < points.length - 1; i++) {
      page.graphics.drawLine(pen, mapPoint(points[i]), mapPoint(points[i + 1]));
    }
  });

  static Future<void> addSignature(String path, int pageNumber, String name) =>
      _edit(path, (document) {
        final page = _page(document, pageNumber);
        final size = page.getClientSize();
        page.graphics.drawString(
          name,
          PdfStandardFont(
            PdfFontFamily.helvetica,
            24,
            style: PdfFontStyle.italic,
          ),
          brush: PdfBrushes.black,
          bounds: Rect.fromLTWH(40, size.height - 100, size.width - 80, 42),
        );
      });

  static Future<void> insertBlankPage(String path, int beforePage) =>
      _edit(path, (document) {
        final index = (beforePage - 1).clamp(0, document.pages.count);
        final size = index < document.pages.count
            ? document.pages[index].size
            : document.pageSettings.size;
        document.pages.insert(index, size);
      });

  static Future<void> duplicatePage(String path, int pageNumber) =>
      _edit(path, (document) {
        final index = (pageNumber - 1).clamp(0, document.pages.count - 1);
        final source = document.pages[index];
        final template = source.createTemplate();
        final copy = document.pages.insert(index + 1, source.size);
        copy.graphics.drawPdfTemplate(template, Offset.zero, source.size);
      });

  static Future<void> deletePages(String path, Iterable<int> pageNumbers) =>
      _edit(path, (document) {
        final indexes = pageNumbers.map((page) => page - 1).toSet().toList()
          ..sort((a, b) => b.compareTo(a));
        if (indexes.length >= document.pages.count) {
          throw StateError('A PDF must keep at least one page.');
        }
        for (final index in indexes) {
          if (index >= 0 && index < document.pages.count) {
            document.pages.removeAt(index);
          }
        }
      });

  static Future<void> rotatePages(
    String path,
    Iterable<int> pageNumbers,
  ) => _edit(path, (document) {
    for (final number in pageNumbers) {
      if (number < 1 || number > document.pages.count) continue;
      final page = document.pages[number - 1];
      page.rotation = switch (page.rotation) {
        PdfPageRotateAngle.rotateAngle0 => PdfPageRotateAngle.rotateAngle90,
        PdfPageRotateAngle.rotateAngle90 => PdfPageRotateAngle.rotateAngle180,
        PdfPageRotateAngle.rotateAngle180 => PdfPageRotateAngle.rotateAngle270,
        PdfPageRotateAngle.rotateAngle270 => PdfPageRotateAngle.rotateAngle0,
      };
    }
  });

  static Future<bool> undo(String path) async {
    final history = _undo[path];
    if (history == null || history.isEmpty) return false;
    await File(path).writeAsBytes(history.removeLast(), flush: true);
    return true;
  }

  static PdfPage _page(PdfDocument document, int pageNumber) {
    if (pageNumber < 1 || pageNumber > document.pages.count) {
      throw RangeError('Page $pageNumber does not exist.');
    }
    return document.pages[pageNumber - 1];
  }

  static Future<void> _edit(
    String path,
    void Function(PdfDocument) action,
  ) async {
    final file = File(path);
    final sourceBytes = await file.readAsBytes();
    final document = PdfDocument(inputBytes: sourceBytes);
    try {
      action(document);
      final result = await document.save();
      _undo.putIfAbsent(path, () => <List<int>>[]).add(sourceBytes);
      await file.writeAsBytes(result, flush: true);
    } finally {
      document.dispose();
    }
  }
}

class EditablePdfObject {
  const EditablePdfObject({
    required this.id,
    required this.type,
    required this.text,
    required this.bounds,
    required this.pageSize,
  });

  final String id;
  final String type;
  final String text;
  final Rect bounds;
  final Size pageSize;
}

class PdfTextSpan {
  const PdfTextSpan(this.text, this.bounds, this.line);
  final String text;
  final Rect bounds;
  final int line;
}

class PdfTextSelection {
  const PdfTextSelection(this.text, this.bounds);
  const PdfTextSelection.empty() : text = '', bounds = const [];
  final String text;
  final List<Rect> bounds;
}
