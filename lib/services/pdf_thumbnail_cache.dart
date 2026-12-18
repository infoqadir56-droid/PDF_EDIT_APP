import 'dart:typed_data';

import 'package:pdfx/pdfx.dart' as pdfx;

/// Lazily renders PDF pages and keeps only the most recently used thumbnails.
class PdfThumbnailCache {
  PdfThumbnailCache(this.path, {this.capacity = 48, this.scale = .48});

  final String path;
  final int capacity;
  final double scale;
  Future<pdfx.PdfDocument>? _document;
  final Map<int, Future<Uint8List?>> _images = {};

  Future<int> get pageCount async => (await _open()).pagesCount;

  Future<pdfx.PdfDocument> _open() =>
      _document ??= pdfx.PdfDocument.openFile(path);

  Future<Uint8List?> render(int pageNumber) {
    final cached = _images.remove(pageNumber);
    if (cached != null) {
      _images[pageNumber] = cached;
      return cached;
    }
    final future = _render(pageNumber);
    _images[pageNumber] = future;
    while (_images.length > capacity) {
      _images.remove(_images.keys.first);
    }
    return future;
  }

  Future<Uint8List?> _render(int pageNumber) async {
    final document = await _open();
    final page = await document.getPage(pageNumber);
    try {
      final image = await page.render(
        width: page.width * scale,
        height: page.height * scale,
        format: pdfx.PdfPageImageFormat.jpeg,
      );
      return image?.bytes;
    } finally {
      await page.close();
    }
  }

  void dispose() {
    _images.clear();
    final document = _document;
    if (document != null) document.then((value) => value.close());
  }
}
