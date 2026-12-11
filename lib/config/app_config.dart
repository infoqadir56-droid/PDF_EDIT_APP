class AppConfig {
  AppConfig._();

  static const String appVersion = '1.0.0';
  static const String buildId = String.fromEnvironment('BUILD_ID', defaultValue: 'local');
  static const String converterProxyUrl = 'https://paperpdf-converter.infoqadir56.workers.dev';
  static String get converterProxyHost => Uri.tryParse(converterProxyUrl)?.host ?? 'unknown';
  static const int cloudConversionsPerDay = 3;
  static const int maxCloudFileBytes = 20 * 1024 * 1024;
}
