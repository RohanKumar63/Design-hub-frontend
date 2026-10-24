/// Auth limits in one place (PRD §16: keep config values in single files).
///
/// The server enforces the OTP limits; the app uses the same numbers so the
/// screen can explain them. Keep both sides in step.
abstract final class AuthConfig {
  static const int otpLength = 6;

  /// Wait between "Resend code" taps.
  static const int otpResendSeconds = 30;

  /// How long one emailed code stays valid.
  static const Duration otpValidFor = Duration(minutes: 10);

  /// Wrong codes allowed before the pending sign-up is discarded.
  static const int otpMaxAttempts = 5;

  /// New codes that may be requested for one sign-up.
  static const int otpMaxResends = 3;

  static const int minPasswordLength = 8;
}
