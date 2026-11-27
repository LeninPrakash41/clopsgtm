import 'package:flutter/foundation.dart';

/// Build-time and platform-aware API configuration.
abstract final class AppConfig {
  static const String configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static const Duration requestTimeout = Duration(seconds: 40);

  static String get apiBaseUrl {
    if (configuredBaseUrl.isNotEmpty) return configuredBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8001';
    }
    return 'http://localhost:8001';
  }
}
