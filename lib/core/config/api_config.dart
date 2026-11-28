import 'is_flutter_test_stub.dart'
    if (dart.library.io) 'is_flutter_test_io.dart';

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

  /// Test-only overrides (set in `test/flutter_test_config.dart`).
  static bool? testUseMockDataOverride;
  static String? testBaseUrlOverride;

  /// Prefix for media paths the backend returns without a host,
  /// e.g. `/uploads/reels/12.jpg`. Empty means "use the path as given".
  static const String mediaBaseUrl = String.fromEnvironment('MEDIA_BASE_URL');

  /// Server address without `/api` (the paths include it).
  /// Reads from `--dart-define=API_BASE_URL=…`, falling back to
  /// [defaultServerUrl] for all app builds.
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static String get baseUrl {
    if (testBaseUrlOverride != null) return testBaseUrlOverride!;
    return _envBaseUrl.isNotEmpty ? _envBaseUrl : defaultServerUrl;
  }

  /// Connect to the real server by default unless `--dart-define=USE_MOCK=true`
  /// or `--dart-define=USE_MOCK_DATA=true` is explicitly passed.
  static const bool _hasMockOverride =
      bool.hasEnvironment('USE_MOCK') || bool.hasEnvironment('USE_MOCK_DATA');

  static bool get useMockData {
    if (testUseMockDataOverride != null) return testUseMockDataOverride!;
    if (_hasMockOverride) {
      return bool.fromEnvironment('USE_MOCK_DATA', defaultValue: false) ||
          bool.fromEnvironment('USE_MOCK', defaultValue: false);
    }
    if (isFlutterTest) return true;
    return false;
  }

  /// "MOCK data" / "REAL data (https://…)", printed when the app starts.
  static String get dataModeLabel =>
      useMockData ? 'MOCK data' : 'REAL data ($baseUrl)';
}
