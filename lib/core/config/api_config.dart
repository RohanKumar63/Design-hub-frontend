/// Backend settings, read from `--dart-define` so each build (dev / staging /
/// prod) points at its own server without code changes:
///
/// ```
/// flutter run --dart-define=MEDIA_BASE_URL=https://cdn.designhub.app
/// ```
abstract final class ApiConfig {
  /// Prefix for media paths the backend returns without a host,
  /// e.g. `/uploads/reels/12.jpg`. Empty means "use the path as given".
  static const String mediaBaseUrl = String.fromEnvironment('MEDIA_BASE_URL');
}
