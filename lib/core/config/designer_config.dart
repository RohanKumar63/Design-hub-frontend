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
}
