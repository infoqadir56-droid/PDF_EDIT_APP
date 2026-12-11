import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

import '../../config/app_config.dart';
import '../../models/conversion_job.dart';
import '../converter.dart';

class CloudConvertApiException implements Exception {
  const CloudConvertApiException(this.code);
  final String code;

  @override
  String toString() => switch (code) {
    'QUOTA_EXCEEDED' => 'The conversion service has reached its daily quota.',
    'DAILY_LIMIT' => 'Daily online conversion limit reached. Try again tomorrow.',
    'TOO_LARGE' => 'File is larger than 20 MB.',
    'UNSUPPORTED' => 'This file format is not supported.',
    'NO_INTERNET' => 'No internet connection. Connect and retry.',
    'PROXY_UNSET' => 'Online conversion is not set up.',
    'APP_CHECK_UNAVAILABLE' => 'Could not get an App Check token.',
    'UNAUTHORIZED' || 'APP_CHECK_MISSING' || 'APP_CHECK_INVALID_SIGNATURE' ||
    'APP_CHECK_BAD_ISSUER' || 'APP_CHECK_BAD_AUDIENCE' || 'APP_CHECK_EXPIRED' ||
    'APP_CHECK_BAD_APP_ID' => 'The conversion service did not authorize this request.',
    'UPLOAD_FAILED' => 'The file upload failed. Please retry.',
    'UPSTREAM_ERROR' => 'Conversion failed on the service. Please retry.',
    'DOWNLOAD_FAILED' => 'The converted file could not be downloaded. Please retry.',
    'TIMEOUT' => 'Conversion timed out. Please retry.',
    'PASSWORD_PROTECTED' => 'This PDF is password-protected. Remove the password and retry.',
    _ => 'Conversion failed. Please retry.',
  };
}

class CloudConvertNaming {
  static String outputPath(ConversionJob job) => job.outputPath;

  static (String, String)? formatsFor(String toolId) => switch (toolId) {
    'pdfWord' => ('pdf', 'docx'),
    'pdfExcel' => ('pdf', 'xlsx'),
    'pdfPowerPoint' => ('pdf', 'pptx'),
    'pdfRtf' => ('pdf', 'rtf'),
    'wordPdf' => ('docx', 'pdf'),
    'excelPdf' => ('xlsx', 'pdf'),
    'powerPointPdf' => ('pptx', 'pdf'),
    'rtfPdf' => ('rtf', 'pdf'),
    'libraryOfficePdf' => ('', 'pdf'),
    _ => null,
  };

  static String formatForLibraryOffice(String path) => switch (
    path.split('.').last.toLowerCase()
  ) {
    'docx' => 'docx',
    'xlsx' => 'xlsx',
    'pptx' => 'pptx',
    _ => 'unsupported',
  };
}

class CloudConvertClient {
  CloudConvertClient({
    required this.baseUrl,
    required this.getAppCheckToken,
    HttpClient? httpClient,
    this.pollInterval = const Duration(seconds: 2),
  }) : _http = httpClient ?? HttpClient();

  final String baseUrl;
  final Future<String?> Function() getAppCheckToken;
  final HttpClient _http;
  final Duration pollInterval;

  Future<Map<String, dynamic>> createJob({
    required String inputFormat,
    required String outputFormat,
    required String fileName,
    required int fileSize,
  }) async => _workerJson('POST', '/job', step: 'create_job', body: {
    'inputFormat': inputFormat,
    'outputFormat': outputFormat,
    'fileName': fileName,
    'fileSize': fileSize,
  });

  Future<void> upload({
    required Map<String, dynamic> upload,
    required File file,
    required void Function(double) onProgress,
    required CancelToken cancel,
  }) async {
    final url = Uri.parse(upload['url'] as String);
    if (url.scheme != 'https') throw const CloudConvertApiException('FAILED');
    final params = Map<String, dynamic>.from(upload['parameters'] as Map);
    final boundary = '----PaperPdf${DateTime.now().microsecondsSinceEpoch}';
    _cloudLog('upload', path: url.path);
    final request = await _http.postUrl(url).timeout(const Duration(seconds: 20),
      onTimeout: () => throw const CloudConvertApiException('TIMEOUT'));
    request.headers.contentType = ContentType('multipart', 'form-data', parameters: {'boundary': boundary});
    final chunks = <List<int>>[];
    for (final entry in params.entries) {
      chunks.add(utf8.encode('--$boundary\r\nContent-Disposition: form-data; name="${_quote(entry.key)}"\r\n\r\n${entry.value}\r\n'));
    }
    final filePrefix = utf8.encode('--$boundary\r\nContent-Disposition: form-data; name="file"; filename="${_quote(file.uri.pathSegments.last)}"\r\nContent-Type: application/octet-stream\r\n\r\n');
    final suffix = utf8.encode('\r\n--$boundary--\r\n');
    final bodyLength = chunks.fold<int>(filePrefix.length + suffix.length, (sum, chunk) => sum + chunk.length) + await file.length();
    request.contentLength = bodyLength;
    var sent = 0;
    await request.addStream(_multipartBody(chunks, filePrefix, file, suffix, cancel, (length) {
      sent += length;
      onProgress(CloudConvertProgress.upload(sent, bodyLength));
    })).timeout(const Duration(seconds: 60),
      onTimeout: () => throw const CloudConvertApiException('TIMEOUT'));
    final response = await request.close().timeout(const Duration(seconds: 60),
      onTimeout: () => throw const CloudConvertApiException('TIMEOUT'));
    _cloudLog('upload', path: url.path, status: response.statusCode,
      errorCode: response.statusCode >= 200 && response.statusCode < 300 ? null : 'UPLOAD_FAILED');
    await response.drain<void>().timeout(const Duration(seconds: 30),
      onTimeout: () => throw const CloudConvertApiException('TIMEOUT'));
    if (cancel.isCancelled) throw const ConversionCancelledException();
    if (response.statusCode < 200 || response.statusCode >= 300) throw const CloudConvertApiException('UPLOAD_FAILED');
    onProgress(0.4);
  }

  Future<Map<String, dynamic>> getJob(String id) => _workerJson('GET', '/job/${Uri.encodeComponent(id)}', step: 'poll');
  Future<void> deleteJob(String id) async { await _workerJson('DELETE', '/job/${Uri.encodeComponent(id)}', step: 'poll'); }

  Future<File> download({
    required String url,
    required File destination,
    required void Function(double) onProgress,
    required CancelToken cancel,
  }) async {
    final uri = Uri.parse(url);
    if (uri.scheme != 'https') throw const CloudConvertApiException('FAILED');
    _cloudLog('download', path: uri.path);
    final request = await _http.getUrl(uri).timeout(const Duration(seconds: 20),
      onTimeout: () => throw const CloudConvertApiException('TIMEOUT'));
    final response = await request.close().timeout(const Duration(seconds: 60),
      onTimeout: () => throw const CloudConvertApiException('TIMEOUT'));
    _cloudLog('download', path: uri.path, status: response.statusCode,
      errorCode: response.statusCode >= 200 && response.statusCode < 300 ? null : 'DOWNLOAD_FAILED');
    if (response.statusCode < 200 || response.statusCode >= 300) throw const CloudConvertApiException('DOWNLOAD_FAILED');
    await destination.parent.create(recursive: true);
    final sink = destination.openWrite();
    var received = 0;
    final total = response.contentLength;
    try {
      await for (final bytes in response.timeout(const Duration(seconds: 60))) {
        if (cancel.isCancelled) throw const ConversionCancelledException();
        sink.add(bytes);
        received += bytes.length;
        if (total > 0) onProgress(CloudConvertProgress.download(received, total));
      }
      await sink.flush();
    } catch (_) {
      await sink.close();
      if (await destination.exists()) await destination.delete();
      rethrow;
    }
    await sink.close();
    onProgress(1);
    return destination;
  }

  Future<Map<String, dynamic>> _workerJson(String method, String path, {required String step, Object? body}) async {
    String? token;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        _cloudLog('get_app_check_token', path: path);
        token = await getAppCheckToken().timeout(const Duration(seconds: 8));
        if (token != null && token.isNotEmpty) break;
      } catch (_) {
        // Retry token acquisition once; never log token provider exceptions.
      }
    }
    if (token == null || token.isEmpty) {
      _cloudLog('get_app_check_token', path: path, errorCode: 'APP_CHECK_UNAVAILABLE');
      throw const CloudConvertApiException('APP_CHECK_UNAVAILABLE');
    }
    final uri = Uri.parse('$baseUrl$path');
    _cloudLog(step, path: _safeRoute(path));
    final request = await _http.openUrl(method, uri).timeout(const Duration(seconds: 20),
      onTimeout: () => throw const CloudConvertApiException('TIMEOUT'));
    request.headers.set('X-Firebase-AppCheck', token);
    request.headers.contentType = ContentType.json;
    if (body != null) request.write(jsonEncode(body));
    final response = await request.close().timeout(const Duration(seconds: 30),
      onTimeout: () => throw const CloudConvertApiException('TIMEOUT'));
    final text = await utf8.decoder.bind(response).join().timeout(const Duration(seconds: 30),
      onTimeout: () => throw const CloudConvertApiException('TIMEOUT'));
    Map<String, dynamic> data;
    try { data = jsonDecode(text) as Map<String, dynamic>; } catch (_) {
      _cloudLog(step, path: _safeRoute(path), status: response.statusCode, errorCode: 'UPSTREAM_ERROR');
      throw const CloudConvertApiException('UPSTREAM_ERROR');
    }
    final errorCode = data['error'] as String? ??
        (data['status'] == 'error' ? 'UPSTREAM_ERROR' : null);
    final diagnosticErrorCode = data['error'] as String? ?? 'UPSTREAM_ERROR';
    _cloudLog(step, path: _safeRoute(path), status: response.statusCode,
      errorCode: response.statusCode < 200 || response.statusCode >= 300 || data['status'] == 'error'
          ? diagnosticErrorCode
          : null);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if ((response.statusCode == 401 || response.statusCode == 403) && errorCode == null) {
        throw const CloudConvertApiException('UNAUTHORIZED');
      }
      throw CloudConvertApiException(errorCode ?? 'UPSTREAM_ERROR');
    }
    return data;
  }

  String _quote(String value) => value.replaceAll('"', '_').replaceAll('\r', '_').replaceAll('\n', '_');

  Stream<List<int>> _multipartBody(
    List<List<int>> fields,
    List<int> filePrefix,
    File file,
    List<int> suffix,
    CancelToken cancel,
    void Function(int) onFileChunk,
  ) async* {
    for (final field in fields) { yield field; }
    yield filePrefix;
    await for (final chunk in file.openRead()) {
      if (cancel.isCancelled) throw const ConversionCancelledException();
      onFileChunk(chunk.length);
      yield chunk;
    }
    yield suffix;
  }
}

String _safeRoute(String path) => path.startsWith('/job/') ? '/job/{id}' : Uri.parse(path).path;

void _cloudLog(String step, {String? path, int? status, String? errorCode}) {
  if (!kDebugMode) return;
  debugPrint('[CLOUD_CONVERT] step=$step${path == null ? '' : ' path=$path'}'
      '${status == null ? '' : ' status=$status'}${errorCode == null ? '' : ' error=$errorCode'}');
}

class CloudConvertProgress {
  static double upload(int sent, int total) => total <= 0 ? 0.4 : 0.4 * (sent / total).clamp(0, 1).toDouble();
  static double conversion(num percent) => 0.4 + 0.5 * (percent / 100).clamp(0, 1).toDouble();
  static double download(int received, int total) => total <= 0 ? 0.9 : 0.9 + 0.1 * (received / total).clamp(0, 1).toDouble();
}

class CloudConvertConverter implements Converter {
  CloudConvertConverter({
    required this.toolId,
    CloudConvertClient? client,
    String? proxyUrl,
  }) : _client = client ?? CloudConvertClient(
          baseUrl: proxyUrl ?? AppConfig.converterProxyUrl,
          getAppCheckToken: () => FirebaseAppCheck.instance.getToken(),
        );

  final String toolId;
  final CloudConvertClient _client;

  @override
  Future<File> convert(ConversionJob job, void Function(double) onProgress, CancelToken cancel) async {
    if (_client.baseUrl.trim().isEmpty) throw const CloudConvertApiException('PROXY_UNSET');
    if (job.sourceFiles.length != 1) throw const FormatException('Select one file for online conversion.');
    final formats = CloudConvertNaming.formatsFor(toolId);
    if (formats == null) throw const CloudConvertApiException('UNSUPPORTED');
    final input = File(job.sourceFiles.single);
    if (!await input.exists()) throw const FileSystemException('The selected file no longer exists.');
    final size = await input.length();
    if (size > AppConfig.maxCloudFileBytes) throw const CloudConvertApiException('TOO_LARGE');
    final handle = await input.open();
    await handle.close();
    final probe = await InternetAddress.lookup('cloudconvert.com').timeout(const Duration(seconds: 8));
    if (probe.isEmpty) throw const CloudConvertApiException('NO_INTERNET');

    var inputFormat = formats.$1;
    if (toolId == 'libraryOfficePdf') {
      inputFormat = CloudConvertNaming.formatForLibraryOffice(input.path);
      if (inputFormat == 'unsupported') throw const CloudConvertApiException('UNSUPPORTED');
    } else if (toolId == 'wordPdf') {
      inputFormat = _extensionIn(input.path, const {'doc', 'docx'});
    } else if (toolId == 'excelPdf') {
      inputFormat = _extensionIn(input.path, const {'xls', 'xlsx'});
    } else if (toolId == 'powerPointPdf') {
      inputFormat = _extensionIn(input.path, const {'ppt', 'pptx'});
    }
    if (inputFormat == 'unsupported') throw const CloudConvertApiException('UNSUPPORTED');
    if (inputFormat == 'pdf') {
      try {
        final pdf = sf.PdfDocument(inputBytes: await input.readAsBytes());
        pdf.dispose();
      } catch (_) {
        throw const CloudConvertApiException('PASSWORD_PROTECTED');
      }
    }
    await CloudConversionUsage.reserve();

    String? jobId;
    try {
      final created = await _client.createJob(
        inputFormat: inputFormat, outputFormat: formats.$2,
        fileName: input.uri.pathSegments.last, fileSize: size,
      );
      jobId = created['jobId'] as String;
      await _client.upload(upload: Map<String, dynamic>.from(created['upload'] as Map), file: input,
        onProgress: onProgress, cancel: cancel);
      while (!cancel.isCancelled) {
        final status = await _client.getJob(jobId);
        if (status['status'] == 'error') throw CloudConvertApiException(status['error'] as String? ?? 'FAILED');
        if (status['status'] == 'finished') {
          onProgress(0.9);
          final output = await _client.download(url: status['url'] as String, destination: File(CloudConvertNaming.outputPath(job)),
            onProgress: onProgress, cancel: cancel);
          try { await _client.deleteJob(jobId); } catch (_) {}
          return output;
        }
        onProgress(CloudConvertProgress.conversion((status['progress'] as num?) ?? 0));
        await Future<void>.delayed(_client.pollInterval);
      }
      throw const ConversionCancelledException();
    } catch (_) {
      if (jobId != null) {
        try { await _client.deleteJob(jobId); } catch (_) {}
      }
      final partial = File(CloudConvertNaming.outputPath(job));
      if (await partial.exists()) await partial.delete();
      rethrow;
    }
  }

  String _extensionIn(String path, Set<String> allowed) {
    final extension = path.split('.').last.toLowerCase();
    return allowed.contains(extension) ? extension : 'unsupported';
  }
}

class CloudConversionUsage {
  static Future<bool> reserve({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final today = now ?? DateTime.now();
    final day = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    if (prefs.getString('cloudConversions.day') != day) {
      await prefs.setString('cloudConversions.day', day);
      await prefs.setInt('cloudConversions.count', 0);
    }
    final count = prefs.getInt('cloudConversions.count') ?? 0;
    if (count >= AppConfig.cloudConversionsPerDay) throw const CloudConvertApiException('DAILY_LIMIT');
    await prefs.setInt('cloudConversions.count', count + 1);
    return true;
  }
}
