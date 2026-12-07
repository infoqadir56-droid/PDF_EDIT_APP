import 'dart:io';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../models/conversion_job.dart';
import '../converter.dart';

class MarkdownToPdfConverter implements Converter {
  const MarkdownToPdfConverter();

  @override
  Future<File> convert(ConversionJob job, void Function(double) onProgress, CancelToken cancel) async {
    final sources = <(String, String)>[];
    for (var index = 0; index < job.sourceFiles.length; index++) {
      if (cancel.isCancelled) throw const ConversionCancelledException();
      final file = File(job.sourceFiles[index]);
      sources.add((file.uri.pathSegments.last, await file.readAsString()));
      onProgress((index + 1) / job.sourceFiles.length);
    }
    final content = <pw.Widget>[];
    for (final (name, markdown) in sources) {
      content.addAll(_blocks(markdown));
      if (sources.length > 1 && name != sources.last.$1) content.add(pw.SizedBox(height: 10));
    }
    if (cancel.isCancelled) throw const ConversionCancelledException();
    final document = pw.Document();
    document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (_) => content,
    ));
    final output = File(job.outputPath);
    await output.parent.create(recursive: true);
    await output.writeAsBytes(await document.save(), flush: true);
    onProgress(1);
    return output;
  }

  List<pw.Widget> _blocks(String markdown) {
    final lines = markdown.replaceAll('\r\n', '\n').split('\n');
    final widgets = <pw.Widget>[];
    var index = 0;
    while (index < lines.length) {
      final line = lines[index];
      if (line.trim().isEmpty) { index++; continue; }
      if (line.trimLeft().startsWith('```')) {
        index++;
        final code = <String>[];
        while (index < lines.length && !lines[index].trimLeft().startsWith('```')) { code.add(lines[index++]); }
        if (index < lines.length) index++;
        widgets.add(pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(10),
          margin: const pw.EdgeInsets.symmetric(vertical: 5),
          color: PdfColors.grey200,
          child: pw.Text(code.join('\n'), style: const pw.TextStyle(fontSize: 9)),
        ));
        continue;
      }
      final heading = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(line);
      if (heading != null) {
        final level = heading.group(1)!.length;
        widgets.add(pw.Padding(
          padding: const pw.EdgeInsets.only(top: 8, bottom: 4),
          child: pw.RichText(text: pw.TextSpan(children: _inline(heading.group(2)!, fontSize: 22 - level * 1.5, bold: true))),
        ));
        index++;
        continue;
      }
      final bullet = RegExp(r'^\s*[-*+]\s+(.*)$').firstMatch(line);
      final numbered = RegExp(r'^\s*(\d+)[.)]\s+(.*)$').firstMatch(line);
      if (bullet != null || numbered != null) {
        final text = bullet?.group(1) ?? numbered!.group(2)!;
        final marker = numbered == null ? '• ' : '${numbered.group(1)}. ';
        widgets.add(pw.Padding(padding: const pw.EdgeInsets.only(left: 12, bottom: 3), child: pw.RichText(text: pw.TextSpan(children: [pw.TextSpan(text: marker), ..._inline(text)]))));
        index++;
        continue;
      }
      final paragraph = <String>[line];
      index++;
      while (index < lines.length && lines[index].trim().isNotEmpty &&
          !lines[index].trimLeft().startsWith('```') &&
          !RegExp(r'^(#{1,6})\s+|^\s*[-*+]\s+|^\s*\d+[.)]\s+').hasMatch(lines[index])) {
        paragraph.add(lines[index++]);
      }
      widgets.add(pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 7),
        child: pw.RichText(text: pw.TextSpan(children: _inline(paragraph.join(' ')))),
      ));
    }
    return widgets;
  }

  List<pw.TextSpan> _inline(String text, {double fontSize = 11, bool bold = false}) {
    final spans = <pw.TextSpan>[];
    final token = RegExp(r'\[([^\]]+)\]\(([^)]+)\)|\*\*(.+?)\*\*|__(.+?)__|\*(.+?)\*|_(.+?)_');
    var cursor = 0;
    for (final match in token.allMatches(text)) {
      if (match.start > cursor) spans.add(pw.TextSpan(text: text.substring(cursor, match.start), style: pw.TextStyle(fontSize: fontSize, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)));
      final label = match.group(1);
      if (label != null) {
        spans.add(pw.TextSpan(text: label, annotation: pw.AnnotationUrl(match.group(2)!), style: pw.TextStyle(fontSize: fontSize, color: PdfColors.blue, decoration: pw.TextDecoration.underline)));
      } else {
        final strong = match.group(3) ?? match.group(4);
        final emphasis = match.group(5) ?? match.group(6);
        spans.add(pw.TextSpan(text: strong ?? emphasis, style: pw.TextStyle(fontSize: fontSize, fontWeight: strong != null || bold ? pw.FontWeight.bold : pw.FontWeight.normal, fontStyle: emphasis != null ? pw.FontStyle.italic : pw.FontStyle.normal)));
      }
      cursor = match.end;
    }
    if (cursor < text.length) spans.add(pw.TextSpan(text: text.substring(cursor), style: pw.TextStyle(fontSize: fontSize, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)));
    return spans;
  }
}
