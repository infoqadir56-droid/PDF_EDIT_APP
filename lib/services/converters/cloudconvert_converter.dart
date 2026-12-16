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
  const CloudConvertApiException(this.code, {this.statusCode, this.diagnostic});
  final String code;
  final int? statusCode;
  final CloudConversionDiagnostic? diagnostic;

  @override
  String toString() => switch (code) {
    'QUOTA_EXCEEDED' => 'The conversion service has reached its daily quota.',
    'DAILY_LIMIT' =>
      'Daily online conversion limit reached. Try again tomorrow.',
    'TOO_LARGE' => 'File is larger than 20 MB.',
    'UNSUPPORTED' => 'This file format is not supported.',
    'NO_INTERNET' => 'No internet connection. Connect and retry.',
    'PROXY_UNSET' => 'Online conversion is not set up.',
    'APP_CHECK_UNAVAILABLE' => 'No App Check token was available.',
    'UNAUTHORIZED' ||
    'APP_CHECK_MISSING' ||
    'APP_CHECK_INVALID_SIGNATURE' ||
    'APP_CHECK_BAD_ISSUER' ||
    'APP_CHECK_BAD_AUDIENCE' ||
    'APP_CHECK_EXPIRED' ||
    'APP_CHECK_BAD_APP_ID' =>
      'The conversion service did not authorize this request.',
    'UPLOAD_FAILED' => 'The file upload failed. Please retry.',
    'UPSTREAM_ERROR' => 'Conversion failed on the service. Please retry.',
    'DOWNLOAD_FAILED' =>
      'The converted file could not be downloaded. Please retry.',
    'TIMEOUT' => 'Conversion timed out. Please retry.',
    'PASSWORD_PROTECTED' =>
      'This PDF is password-protected. Remove the password and retry.',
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
    'libraryOfficePdf' => ('', 'pdf'),
    _ => null,
  };

  static String formatForLibraryOffice(String path) =>
      switch (path.split('.').last.toLowerCase()) {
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
  final Map<String, CloudConversionDiagnostic> _diagnostics = {};

  CloudConversionDiagnostic? diagnosticFor(String jobId) => _diagnostics[jobId];

  void clearDiagnostics(String jobId) => _diagnostics.remove(jobId);

  CloudConversionDiagnostic _recordDiagnostic(
    String jobId,
    String step, {
    int? statusCode,
    required String code,
    required String exceptionType,
    required int elapsedMs,
  }) {
    final diagnostic = CloudConversionDiagnostic(
      step: step,
      statusCode: statusCode,
      code: code,
      exceptionType: exceptionType,
      elapsedMs: elapsedMs,
      host: Uri.tryParse(baseUrl)?.host ?? 'unknown',
    );
    _diagnostics[jobId] = diagnostic;
    return diagnostic;
  }

  Future<T> _networkStep<T>(
    String jobId,
    String step,
    Duration timeout,
    Future<T> Function() action, {
    int? Function()? responseStatus,
    String? Function()? responseCode,
  }) async {
    final stopwatch = Stopwatch()..start();
    try {
      final result = await action().timeout(timeout);
      _recordDiagnostic(
        jobId,
        step,
        statusCode: responseStatus?.call(),
        code: responseCode?.call() ?? 'OK',
        exceptionType: 'None',
        elapsedMs: stopwatch.elapsedMilliseconds,
      );
      return result;
    } catch (error) {
      if (error is ConversionCancelledException) rethrow;
      final code = error is CloudConvertApiException
          ? error.code
          : error is TimeoutException
          ? 'TIMEOUT'
          : error is SocketException
          ? 'NO_INTERNET'
          : 'UPSTREAM_ERROR';
      final diagnostic = _recordDiagnostic(
        jobId,
        step,
        statusCode: error is CloudConvertApiException
            ? error.statusCode ?? responseStatus?.call()
            : responseStatus?.call(),
        code: code,
        exceptionType: error.runtimeType.toString(),
        elapsedMs: stopwatch.elapsedMilliseconds,
      );
      if (diagnostic.statusCode == null) {
        _cloudLog(step, errorCode: code);
      }
      if (error is CloudConvertApiException) {
        throw CloudConvertApiException(
          code,
          statusCode: diagnostic.statusCode,
          diagnostic: diagnostic,
        );
      }
      throw CloudConvertApiException(code, diagnostic: diagnostic);
    }
  }

  Future<Map<String, dynamic>> createJob({
    required String diagnosticKey,
    required String inputFormat,
    required String outputFormat,
    required String fileName,
    required int fileSize,
  }) async => _workerJson(
    'POST',
    '/job',
    step: 'create_job',
    diagnosticKey: diagnosticKey,
    body: {
      'inputFormat': inputFormat,
      'outputFormat': outputFormat,
      'fileName': fileName,
      'fileSize': fileSize,
    },
  );

  Future<void> upload({
    required String diagnosticKey,
    required Map<String, dynamic> upload,
    required File file,
    required void Function(double) onProgress,
    required CancelToken cancel,
  }) async {
    final url = Uri.parse(upload['url'] as String);
    final params = Map<String, dynamic>.from(upload['parameters'] as Map);
    final boundary = '----PaperPdf${DateTime.now().microsecondsSinceEpoch}';
    _cloudLog('upload', path: url.path);
    final chunks = <List<int>>[];
    for (final entry in params.entries) {
      chunks.add(
        utf8.encode(
          '--$boundary\r\nContent-Disposition: form-data; name="${_quote(entry.key)}"\r\n\r\n${entry.value}\r\n',
        ),
      );
    }
    final filePrefix = utf8.encode(
      '--$boundary\r\nContent-Disposition: form-data; name="file"; filename="${_quote(file.uri.pathSegments.last)}"\r\nContent-Type: application/octet-stream\r\n\r\n',
    );
    final suffix = utf8.encode('\r\n--$boundary--\r\n');
    int? responseStatus;
    String? responseCode;
    if (url.scheme != 'https') {
      final diagnostic = _recordDiagnostic(
        diagnosticKey,
        'upload',
        code: 'UPLOAD_FAILED',
        exceptionType: 'FormatException',
        elapsedMs: 0,
      );
      throw CloudConvertApiException('UPLOAD_FAILED', diagnostic: diagnostic);
    }
    await _networkStep(
      diagnosticKey,
      'upload',
      const Duration(seconds: 90),
      () async {
        final bodyLength =
            chunks.fold<int>(
              filePrefix.length + suffix.length,
              (sum, chunk) => sum + chunk.length,
            ) +
            await file.length();
        final request = await _http.postUrl(url);
        request.headers.contentType = ContentType(
          'multipart',
          'form-data',
          parameters: {'boundary': boundary},
        );
        request.contentLength = bodyLength;
        var sent = 0;
        await request
            .addStream(
              _multipartBody(chunks, filePrefix, file, suffix, cancel, (
                length,
              ) {
                sent += length;
                onProgress(CloudConvertProgress.upload(sent, bodyLength));
              }),
            )
            .timeout(const Duration(seconds: 60));
        final response = await request.close();
        responseStatus = response.statusCode;
        responseCode = responseStatus! >= 200 && responseStatus! < 300
            ? 'OK'
            : 'UPLOAD_FAILED';
        _cloudLog(
          'upload',
          path: url.path,
          status: responseStatus,
          errorCode: responseCode == 'OK' ? null : responseCode,
        );
        await response.drain<void>().timeout(const Duration(seconds: 30));
        if (cancel.isCancelled) throw const ConversionCancelledException();
        if (responseCode != 'OK') {
          throw CloudConvertApiException(
            'UPLOAD_FAILED',
            statusCode: responseStatus,
          );
        }
      },
      responseStatus: () => responseStatus,
      responseCode: () => responseCode,
    );
    onProgress(0.4);
  }

  Future<Map<String, dynamic>> getJob(
    String id, {
    required String diagnosticKey,
  }) => _workerJson(
    'GET',
    '/job/${Uri.encodeComponent(id)}',
    step: 'poll',
    diagnosticKey: diagnosticKey,
  );

  Future<void> deleteJob(String id, {required String diagnosticKey}) async {
    await _workerJson(
      'DELETE',
      '/job/${Uri.encodeComponent(id)}',
      step: 'poll',
      diagnosticKey: diagnosticKey,
    );
  }

  Future<File> download({
    required String diagnosticKey,
    required String url,
    required File destination,
    required void Function(double) onProgress,
    required CancelToken cancel,
  }) async {
    final uri = Uri.parse(url);
    int? responseStatus;
    String? responseCode;
    if (uri.scheme != 'https') {
      final diagnostic = _recordDiagnostic(
        diagnosticKey,
        'download',
        code: 'DOWNLOAD_FAILED',
        exceptionType: 'FormatException',
        elapsedMs: 0,
      );
      throw CloudConvertApiException('DOWNLOAD_FAILED', diagnostic: diagnostic);
    }
    _cloudLog('download', path: uri.path);
    try {
      return await _networkStep(
        diagnosticKey,
        'download',
        const Duration(minutes: 3),
        () async {
          final request = await _http
              .getUrl(uri)
              .timeout(const Duration(seconds: 20));
          final response = await request.close().timeout(
            const Duration(seconds: 20),
          );
          responseStatus = response.statusCode;
          responseCode = responseStatus! >= 200 && responseStatus! < 300
              ? 'OK'
              : 'DOWNLOAD_FAILED';
          _cloudLog(
            'download',
            path: uri.path,
            status: responseStatus,
            errorCode: responseCode == 'OK' ? null : responseCode,
          );
          if (responseCode != 'OK') {
            throw CloudConvertApiException(
              'DOWNLOAD_FAILED',
              statusCode: responseStatus,
            );
          }
          await destination.parent.create(recursive: true);
          final sink = destination.openWrite();
          var received = 0;
          final total = response.contentLength;
          try {
            await for (final bytes in response.timeout(
              const Duration(seconds: 30),
            )) {
              if (cancel.isCancelled)
                throw const ConversionCancelledException();
              sink.add(bytes);
              received += bytes.length;
              if (total > 0)
                onProgress(CloudConvertProgress.download(received, total));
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
        },
        responseStatus: () => responseStatus,
        responseCode: () => responseCode,
      );
    } catch (_) {
      if (await destination.exists()) await destination.delete();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _workerJson(
    String method,
    String path, {
    required String step,
    required String diagnosticKey,
    Object? body,
  }) async {
    String? token;
    final tokenWatch = Stopwatch()..start();
    String tokenExceptionType = 'AppCheckUnavailable';
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        _cloudLog('get_app_check_token', path: path);
        token = await getAppCheckToken().timeout(const Duration(seconds: 10));
        if (token != null && token.isNotEmpty) {
          _recordDiagnostic(
            diagnosticKey,
            'get_app_check_token',
            code: 'OK',
            exceptionType: 'None',
            elapsedMs: tokenWatch.elapsedMilliseconds,
          );
          break;
        }
      } catch (error) {
        tokenExceptionType = error.runtimeType.toString();
      }
    }
    if (token == null || token.isEmpty) {
      final diagnostic = _recordDiagnostic(
        diagnosticKey,
        'get_app_check_token',
        code: 'APP_CHECK_UNAVAILABLE',
        exceptionType: tokenExceptionType,
        elapsedMs: tokenWatch.elapsedMilliseconds,
      );
      _cloudLog('get_app_check_token', path: path, errorCode: diagnostic.code);
      throw CloudConvertApiException(
        'APP_CHECK_UNAVAILABLE',
        diagnostic: diagnostic,
      );
    }
    int? responseStatus;
    String? responseCode;
    return _networkStep(
      diagnosticKey,
      step,
      const Duration(seconds: 20),
      () async {
        final uri = Uri.parse('$baseUrl$path');
        _cloudLog(step, path: _safeRoute(path));
        final request = await _http.openUrl(method, uri);
        request.headers.set('X-Firebase-AppCheck', token!);
        request.headers.contentType = ContentType.json;
        if (body != null) request.write(jsonEncode(body));
        final response = await request.close();
        responseStatus = response.statusCode;
        final text = await utf8.decoder.bind(response).join();
        Map<String, dynamic> data;
        try {
          data = jsonDecode(text) as Map<String, dynamic>;
        } catch (_) {
          responseCode = 'UPSTREAM_ERROR';
          _cloudLog(
            step,
            path: _safeRoute(path),
            status: responseStatus,
            errorCode: responseCode,
          );
          throw CloudConvertApiException(
            'UPSTREAM_ERROR',
            statusCode: responseStatus,
          );
        }
        final workerCode =
            data['error'] as String? ??
            (data['status'] == 'error' ? 'UPSTREAM_ERROR' : null);
        responseCode =
            workerCode ??
            (response.statusCode == 401 || response.statusCode == 403
                ? 'UNAUTHORIZED'
                : response.statusCode < 200 || response.statusCode >= 300
                ? 'UPSTREAM_ERROR'
                : 'OK');
        _cloudLog(
          step,
          path: _safeRoute(path),
          status: responseStatus,
          errorCode: responseCode == 'OK' ? null : responseCode,
        );
        if (response.statusCode < 200 || response.statusCode >= 300) {
          responseCode =
              workerCode ??
              (response.statusCode == 401 || response.statusCode == 403
                  ? 'UNAUTHORIZED'
                  : 'UPSTREAM_ERROR');
          throw CloudConvertApiException(
            responseCode!,
            statusCode: responseStatus,
          );
        }
        if (data['status'] == 'error') {
          responseCode = workerCode ?? 'UPSTREAM_ERROR';
          throw CloudConvertApiException(
            responseCode!,
            statusCode: responseStatus,
          );
        }
        return data;
      },
      responseStatus: () => responseStatus,
      responseCode: () => responseCode,
    );
  }

  String _quote(String value) =>
      value.replaceAll('"', '_').replaceAll('\r', '_').replaceAll('\n', '_');

  Stream<List<int>> _multipartBody(
    List<List<int>> fields,
    List<int> filePrefix,
    File file,
    List<int> suffix,
    CancelToken cancel,
    void Function(int) onFileChunk,
  ) async* {
    for (final field in fields) {
      yield field;
    }
    yield filePrefix;
    await for (final chunk in file.openRead()) {
      if (cancel.isCancelled) throw const ConversionCancelledException();
      onFileChunk(chunk.length);
      yield chunk;
    }
    yield suffix;
  }
}

String _safeRoute(String path) =>
    path.startsWith('/job/') ? '/job/{id}' : Uri.parse(path).path;

void _cloudLog(String step, {String? path, int? status, String? errorCode}) {
  if (!kDebugMode) return;
  debugPrint(
    '[CLOUD_CONVERT] step=$step${path == null ? '' : ' path=$path'}'
    '${status == null ? '' : ' status=$status'}${errorCode == null ? '' : ' error=$errorCode'}',
  );
}

class CloudConvertProgress {
  static double upload(int sent, int total) =>
      total <= 0 ? 0.4 : 0.4 * (sent / total).clamp(0, 1).toDouble();
  static double conversion(num percent) =>
      0.4 + 0.5 * (percent / 100).clamp(0, 1).toDouble();
  static double download(int received, int total) =>
      total <= 0 ? 0.9 : 0.9 + 0.1 * (received / total).clamp(0, 1).toDouble();
}

class CloudConvertConverter implements Converter {
  CloudConvertConverter({
    required this.toolId,
    CloudConvertClient? client,
    String? proxyUrl,
  }) : _client =
           client ??
           CloudConvertClient(
             baseUrl: proxyUrl ?? AppConfig.converterProxyUrl,
             getAppCheckToken: () => FirebaseAppCheck.instance.getToken(),
           );

  final String toolId;
  final CloudConvertClient _client;

  @override
  Future<File> convert(
    ConversionJob job,
    void Function(double) onProgress,
    CancelToken cancel,
  ) async {
    if (_client.baseUrl.trim().isEmpty)
      throw const CloudConvertApiException('PROXY_UNSET');
    if (job.sourceFiles.length != 1)
      throw const FormatException('Select one file for online conversion.');
    final formats = CloudConvertNaming.formatsFor(toolId);
    if (formats == null) throw const CloudConvertApiException('UNSUPPORTED');
    final input = File(job.sourceFiles.single);
    if (!await input.exists())
      throw const FileSystemException('The selected file no longer exists.');
    final size = await input.length();
    if (size > AppConfig.maxCloudFileBytes)
      throw const CloudConvertApiException('TOO_LARGE');
    final handle = await input.open();
    await handle.close();
    var inputFormat = formats.$1;
    if (toolId == 'libraryOfficePdf') {
      inputFormat = CloudConvertNaming.formatForLibraryOffice(input.path);
      if (inputFormat == 'unsupported')
        throw const CloudConvertApiException('UNSUPPORTED');
    } else if (toolId == 'wordPdf') {
      inputFormat = _extensionIn(input.path, const {'doc', 'docx'});
    } else if (toolId == 'excelPdf') {
      inputFormat = _extensionIn(input.path, const {'xls', 'xlsx'});
    } else if (toolId == 'powerPointPdf') {
      inputFormat = _extensionIn(input.path, const {'ppt', 'pptx'});
    }
    if (inputFormat == 'unsupported')
      throw const CloudConvertApiException('UNSUPPORTED');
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
        diagnosticKey: job.id,
        inputFormat: inputFormat,
        outputFormat: formats.$2,
        fileName: input.uri.pathSegments.last,
        fileSize: size,
      );
      jobId = created['jobId'] as String;
      await _client.upload(
        diagnosticKey: job.id,
        upload: Map<String, dynamic>.from(created['upload'] as Map),
        file: input,
        onProgress: onProgress,
        cancel: cancel,
      );
      while (!cancel.isCancelled) {
        final status = await _client.getJob(jobId, diagnosticKey: job.id);
        if (status['status'] == 'error')
          throw CloudConvertApiException(
            status['error'] as String? ?? 'FAILED',
          );
        if (status['status'] == 'finished') {
          onProgress(0.9);
          final output = await _client.download(
            diagnosticKey: job.id,
            url: status['url'] as String,
            destination: File(CloudConvertNaming.outputPath(job)),
            onProgress: onProgress,
            cancel: cancel,
          );
          try {
            await _client.deleteJob(jobId, diagnosticKey: job.id);
          } catch (_) {}
          _client.clearDiagnostics(job.id);
          return output;
        }
        onProgress(
          CloudConvertProgress.conversion((status['progress'] as num?) ?? 0),
        );
        await Future<void>.delayed(_client.pollInterval);
      }
      throw const ConversionCancelledException();
    } catch (_) {
      if (jobId != null) {
        try {
          await _client.deleteJob(jobId, diagnosticKey: job.id);
        } catch (_) {}
      }
      _client.clearDiagnostics(job.id);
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
    final day =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    if (prefs.getString('cloudConversions.day') != day) {
      await prefs.setString('cloudConversions.day', day);
      await prefs.setInt('cloudConversions.count', 0);
    }
    final count = prefs.getInt('cloudConversions.count') ?? 0;
    if (count >= AppConfig.cloudConversionsPerDay)
      throw const CloudConvertApiException('DAILY_LIMIT');
    await prefs.setInt('cloudConversions.count', count + 1);
    return true;
  }
}
