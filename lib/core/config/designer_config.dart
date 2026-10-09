/// Designer-side limits and rules in one place (PRD §16).
abstract final class DesignerConfig {
  /// Indian GSTIN: 2 digits, 5 letters, 4 digits, letter, alphanumeric, Z, alphanumeric.
  static final RegExp gstPattern = RegExp(
    r'^\d{2}[A-Z]{5}\d{4}[A-Z][A-Z\d]Z[A-Z\d]$',
  );

  static const int serviceDescriptionMaxLength = 300;
  static const int profileBioMaxLength = 500;
  static const int maxServiceImages = 5;
  static const int maxPortfolioImages = 10;
  static const int maxImageBytes = 5 * 1024 * 1024;
}
