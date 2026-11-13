import '../../../auth/domain/auth_repository.dart';

/// Where a designer is in the review process.
enum VerificationStatus {
  /// Details submitted, our team is checking them.
  underReview,

  /// Approved: the designer can set up their store.
  approved,
}

/// The login of a designer whose account is still under review, so the
/// status page can check again (by logging in once more) and go straight
/// in once approved. Memory only: never saved, cleared on approval, on
/// leaving the status page and when the app closes.
abstract final class PendingDesignerLogin {
  static ({String email, String password})? _value;

  static ({String email, String password})? get value => _value;

  static void set({required String email, required String password}) =>
      _value = (email: email, password: password);

  static void clear() => _value = null;
}

/// Everything collected on the designer sign-up form.
class DesignerRegistration {
  const DesignerRegistration({
    required this.fullName,
    required this.email,
    required this.mobile,
    required this.password,
    required this.brandName,
    required this.category,
    required this.gstNumber,
    required this.address,
    required this.location,
    this.latitude,
    this.longitude,
  });

  final String fullName;
  final String email;

  /// 10 digits without +91 ([DesignerConfig.mobilePattern]); for the
  /// admin's review only, never shown on the store.
  final String mobile;
  final String password;
  final String brandName;
  final String category;
  final String gstNumber;

  /// Typed shop / studio address, e.g. "Shop 14, Linking Road".
  final String address;

  /// Place name from "Use my current location" (or typed):
  /// "Bandra West, Mumbai, Maharashtra 400050, India". Required.
  final String location;

  /// The GPS pin when "Use my current location" was used.
  final double? latitude;
  final double? longitude;
}

/// Designer account calls. The mock is swapped for a real data source later
/// without touching the screens.
abstract interface class DesignerAuthRepository {
  /// Creates the account and submits it for review. Throws `AuthException`
  /// with a user-safe message when the backend rejects it. Returns the
  /// email-code step when the backend sends one (the app then shows the
  /// code screen), `null` when the account is submitted at once.
  Future<SignupChallenge?> register(DesignerRegistration registration);

  /// Checks the emailed sign-up code. The account then waits for review
  /// (no sign-in). Throws `OtpException` for a wrong / expired code.
  Future<void> verifyEmail({required String email, required String otp});

  /// Emails a fresh sign-up code.
  Future<SignupChallenge> resendCode(String email);

  Future<VerificationStatus> loadVerificationStatus();
}
