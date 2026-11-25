/// Backend settings, read from `--dart-define` so each build (dev / staging /
/// prod) points at its own server without code changes:
///
/// ```
/// flutter run --dart-define=MEDIA_BASE_URL=https://cdn.flaunze.app
/// ```
abstract final class ApiConfig {
  /// Prefix for media paths the backend returns without a host,
  /// e.g. `/uploads/reels/12.jpg`. Empty means "use the path as given".
  static const String mediaBaseUrl = String.fromEnvironment('MEDIA_BASE_URL');

  /// Server address without `/api` (the paths include it), e.g.
  /// `https://darkened-sagging-bristle.ngrok-free.dev`.
  static const String baseUrl = String.fromEnvironment('API_BASE_URL');

  /// `true` (default) = the app runs on the bundled mock data.
  /// Build against the backend with
  /// `--dart-define=USE_MOCK=false --dart-define=API_BASE_URL=…`.
  /// `USE_MOCK` and `USE_MOCK_DATA` are the same switch; setting either one
  /// to `false` turns the mock data off.
  ///
  /// Easiest: `./tool/build_apk.ps1 real` or `./tool/build_apk.ps1 mock`
  /// (or the two Run configurations in `.vscode/launch.json`).
  static const bool useMockData =
      bool.fromEnvironment('USE_MOCK_DATA', defaultValue: true) &&
      bool.fromEnvironment('USE_MOCK', defaultValue: true);

  /// "MOCK data" / "REAL data (https://…)", printed when the app starts.
  static String get dataModeLabel =>
      useMockData ? 'MOCK data' : 'REAL data ($baseUrl)';
}
