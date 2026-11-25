import 'package:flutter/foundation.dart';

/// Backend settings, read from `--dart-define` so each build (dev / staging /
/// prod) points at its own server without code changes:
///
/// ```
/// flutter run --dart-define=MEDIA_BASE_URL=https://cdn.flaunze.app
/// ```
abstract final class ApiConfig {
  /// Default production server address if none is provided via `--dart-define`.
  static const String defaultServerUrl =
      'https://xrvchha4brib1ubwhpdr54me.200.234.46.28.sslip.io';

  /// Prefix for media paths the backend returns without a host,
  /// e.g. `/uploads/reels/12.jpg`. Empty means "use the path as given".
  static const String mediaBaseUrl = String.fromEnvironment('MEDIA_BASE_URL');

  /// Server address without `/api` (the paths include it).
  /// Reads from `--dart-define=API_BASE_URL=…`, falling back to the production
  /// server address in release builds when not provided.
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static String get baseUrl => _envBaseUrl.isNotEmpty
      ? _envBaseUrl
      : (kReleaseMode ? defaultServerUrl : '');

  /// In release mode (e.g. App Store / production APK builds), always connect
  /// to the real server unless `--dart-define=USE_MOCK=true` is explicitly requested.
  /// In debug/test mode, defaults to mock data unless `--dart-define=USE_MOCK=false`.
  static const bool _hasMockOverride =
      bool.hasEnvironment('USE_MOCK') || bool.hasEnvironment('USE_MOCK_DATA');

  static bool get useMockData {
    if (_hasMockOverride) {
      return bool.fromEnvironment('USE_MOCK_DATA', defaultValue: true) &&
          bool.fromEnvironment('USE_MOCK', defaultValue: true);
    }
    // Release builds (like App Store submission) connect to the real server by default.
    return !kReleaseMode;
  }

  /// "MOCK data" / "REAL data (https://…)", printed when the app starts.
  static String get dataModeLabel =>
      useMockData ? 'MOCK data' : 'REAL data ($baseUrl)';
}
