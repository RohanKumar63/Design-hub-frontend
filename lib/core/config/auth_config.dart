/// Auth limits in one place (PRD §16: keep config values in single files).
abstract final class AuthConfig {
  static const int otpLength = 6;
  static const int otpResendSeconds = 30;
  static const int minPasswordLength = 8;
}
