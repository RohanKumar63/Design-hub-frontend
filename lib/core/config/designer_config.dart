/// Designer-side limits and rules in one place (PRD §16).
abstract final class DesignerConfig {
  /// Indian mobile number without +91: 10 digits starting 6–9.
  static final RegExp mobilePattern = RegExp(r'^[6-9]\d{9}$');

  /// Indian GSTIN: 2 digits, 5 letters, 4 digits, letter, alphanumeric, Z, alphanumeric.
  static final RegExp gstPattern = RegExp(
    r'^\d{2}[A-Z]{5}\d{4}[A-Z][A-Z\d]Z[A-Z\d]$',
  );

  static const int profileBioMaxLength = 500;
  static const int maxServiceImages = 5;
  static const int maxImageBytes = 5 * 1024 * 1024;

  /// Reels / video posts: one MP4 or WebM up to 10 MB
  /// (`POST /api/designer/store/posts/videos`, field `videos`). The server
  /// compresses it and makes it stream at once.
  static const int maxVideoBytes = 10 * 1024 * 1024;
  static const List<String> videoTypes = ['mp4', 'webm'];
}
