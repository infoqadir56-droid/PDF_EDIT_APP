import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/conversion_job.dart';
import 'conversion_strings.dart';

class ConversionNotifications {
  ConversionNotifications._();
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static bool _allowed = true;
  static const int _notificationId = 7301;
  static ConversionStrings _strings = const ConversionStrings(Locale('en'));
  static Future<void> Function(String outputPath)? onOpenPath;

  static Future<bool> explainAndRequest(BuildContext context) async {
    _strings = ConversionStrings(Localizations.localeOf(context));
    if (!Platform.isAndroid) return false;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('conversion.notificationAsked') == true) {
      return _allowed = prefs.getBool('conversion.notificationAllowed') ?? false;
    }
    await prefs.setBool('conversion.notificationAsked', true);
    if (!context.mounted) return false;
    final continueToPermission = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_strings.text('keepTrack')),
        content: Text(_strings.text('permissionText')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(_strings.text('notNow'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(_strings.text('continue'))),
        ],
      ),
    );
    if (continueToPermission != true) {
      await prefs.setBool('conversion.notificationAllowed', false);
      return _allowed = false;
    }
    await _initialize();
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      _allowed = await android?.requestNotificationsPermission() ?? true;
    } catch (_) { _allowed = false; }
    await prefs.setBool('conversion.notificationAllowed', _allowed);
    return _allowed;
  }

  static Future<void> update(List<ConversionJob> jobs, {ConversionJob? completed}) async {
    if (!_allowed || !Platform.isAndroid) return;
    try {
      await _initialize();
      final active = jobs.where((job) => job.status == ConversionStatus.queued || job.status == ConversionStatus.running).toList();
      if (active.isEmpty) {
        if (completed == null) { await _plugin.cancel(id: _notificationId); return; }
        await _plugin.show(id: _notificationId, title: _strings.text('conversionSavedToFiles'), body: completed.outputName, notificationDetails: NotificationDetails(android: AndroidNotificationDetails('conversion_jobs', _strings.text('notificationTitle'), channelDescription: _strings.text('notificationTitle'), importance: Importance.low, priority: Priority.low, playSound: false)), payload: completed.outputPath);
        return;
      }
      final progress = active.where((job) => job.status == ConversionStatus.running).fold<double>(0, (sum, job) => sum + job.progress) / active.length;
      final count = active.fold<int>(0, (sum, job) => sum + job.sourceFiles.length);
      await _plugin.show(id: _notificationId, title: _strings.text('notificationTitle'), body: _strings.countFiles(count), notificationDetails: NotificationDetails(android: AndroidNotificationDetails('conversion_jobs', _strings.text('notificationTitle'), channelDescription: _strings.text('notificationTitle'), importance: Importance.low, priority: Priority.low, playSound: false, onlyAlertOnce: true, ongoing: true, showProgress: true, maxProgress: 100, progress: (progress * 100).round())), payload: active.first.outputPath);
    } catch (_) {}
  }

  static Future<void> initializeAndHandleLaunch() async {
    if (!Platform.isAndroid) return;
    try {
      await _initialize();
      final details = await _plugin.getNotificationAppLaunchDetails();
      final payload = details?.notificationResponse?.payload;
      if (details?.didNotificationLaunchApp == true && payload != null) {
        onOpenPath?.call(payload);
      }
    } catch (_) {}
  }

  static Future<void> _initialize() async {
    if (_initialized) return;
    await _plugin.initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')), onDidReceiveNotificationResponse: (response) {
      final path = response.payload;
      if (path != null) onOpenPath?.call(path);
    });
    _initialized = true;
  }
}
