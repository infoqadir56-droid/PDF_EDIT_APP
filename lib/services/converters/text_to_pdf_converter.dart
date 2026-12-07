import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../models/conversion_job.dart';
import '../converter.dart';

class TextToPdfConverter implements Converter {
  const TextToPdfConverter();

  @override
  Future<File> convert(ConversionJob job, void Function(double) onProgress, CancelToken cancel) async {
    final contents = <String>[];
    for (var index = 0; index < job.sourceFiles.length; index++) {
      if (cancel.isCancelled) throw const ConversionCancelledException();
      contents.add(await File(job.sourceFiles[index]).readAsString(encoding: utf8));
      onProgress((index + 1) / job.sourceFiles.length);
    }
    final text = contents.join('\n\n');
    if (text.trim().isEmpty) throw const FormatException('The text file is empty.');
    final rtl = RegExp(r'[\u0590-\u08FF]').hasMatch(text);
    final font = await _unicodeFont();
    if (text.runes.any((rune) => rune > 255) && font == null) {
      throw StateError('No Unicode font is available on this device.');
    }
    final document = pw.Document();
    document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (_) => [
        pw.Text(text, textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
          textAlign: rtl ? pw.TextAlign.right : pw.TextAlign.left,
          style: pw.TextStyle(font: font, fontSize: 11, lineSpacing: 3)),
      ],
    ));
    if (cancel.isCancelled) throw const ConversionCancelledException();
    final output = File(job.outputPath);
    await output.parent.create(recursive: true);
    await output.writeAsBytes(await document.save(), flush: true);
    onProgress(1);
    return output;
  }

  Future<pw.Font?> _unicodeFont() async {
    final candidates = Platform.isAndroid
        ? ['/system/fonts/NotoNaskhArabic-Regular.ttf', '/system/fonts/NotoNaskhArabicUI-Regular.ttf', '/system/fonts/NotoSansArabic-Regular.ttf']
        : Platform.isWindows
        ? [r'C:\Windows\Fonts\arial.ttf']
        : ['/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', '/usr/share/fonts/truetype/noto/NotoNaskhArabic-Regular.ttf'];
    for (final path in candidates) {
      final file = File(path);
      if (await file.exists()) return pw.Font.ttf(ByteData.sublistView(await file.readAsBytes()));
    }
    return null;
  }
}
