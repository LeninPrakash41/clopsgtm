import 'package:flutter/foundation.dart';

/// Build-time and platform-aware API configuration.
abstract final class AppConfig {
  static const String configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static const Duration requestTimeout = Duration(seconds: 40);

  /// Global asset path for the app logo; falls back to the default vector badge
  /// when the image file is not present yet.
  static const String logoAssetPath = 'assets/images/logo.png';

  static String get apiBaseUrl => resolveApiBaseUrl(
    configuredUrl: configuredBaseUrl,
    isReleaseMode: kReleaseMode,
    isWeb: kIsWeb,
    platform: defaultTargetPlatform,
  );

  /// Resolves the API base URL and blocks missing or insecure URLs in release builds.
  @visibleForTesting
  static String resolveApiBaseUrl({
    required String configuredUrl,
    required bool isReleaseMode,
    required bool isWeb,
    required TargetPlatform platform,
  }) {
    final trimmed = configuredUrl.trim().replaceAll(RegExp(r'/+$'), '');

    if (isReleaseMode) {
      if (trimmed.isEmpty) {
        throw StateError(
          'API_BASE_URL must be set with --dart-define=API_BASE_URL=https://... for release builds.',
        );
      }
      final uri = Uri.tryParse(trimmed);
      if (uri == null || uri.scheme.toLowerCase() != 'https' || uri.host.isEmpty) {
        throw StateError(
          'Release builds require an HTTPS API_BASE_URL (got "$trimmed").',
        );
      }
      return trimmed;
    }

    if (trimmed.isNotEmpty) return trimmed;
    if (!isWeb && platform == TargetPlatform.android) {
      return 'http://10.0.2.2:8001';
    }
    return 'http://localhost:8001';
  }
}
