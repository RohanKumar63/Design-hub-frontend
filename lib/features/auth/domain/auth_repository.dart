import '../../../core/session/session.dart';
import '../../../core/session/user_role.dart';

/// Thrown with a message that is safe to show to the user.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Designer login refused because the team has not approved the account
/// yet. The login screen sends the designer to the status page instead of
/// showing an error.
class AccountUnderReviewException extends AuthException {
  const AccountUnderReviewException([
    super.message = 'Your account is still under review.',
  ]);
}

/// A wrong, expired or used-up sign-up code. [attemptsLeft] is how many more
/// tries the server allows; [mustRestart] means the pending sign-up is gone
/// (too many wrong codes, or it expired) and the user has to sign up again.
class OtpException extends AuthException {
  const OtpException(
    super.message, {
    this.attemptsLeft,
    this.mustRestart = false,
  });

  final int? attemptsLeft;
  final bool mustRestart;
}

/// A sign-up waiting for its email code. Nothing is signed in yet; the
/// password stays on the server and is never kept on the phone.
class SignupChallenge {
  const SignupChallenge({
    required this.email,
    required this.fullName,
    required this.expiresAt,
    this.resendsLeft,
    this.role = UserRole.user,
  });

  /// Whose sign-up: a designer's code screen leads to "under review"
  /// instead of signing in.
  final UserRole role;

  /// Where the code was sent (as the server stored it).
  final String email;
  final String fullName;

  /// When the current code stops working.
  final DateTime expiresAt;

  /// How many more codes may be requested; `null` = not reported.
  final int? resendsLeft;
}

/// Sign-in and password-recovery calls. The mock is swapped for a real data
/// source later without touching the screens.
abstract interface class AuthRepository {
  /// Signs in to [role]'s side of the app and returns the account. Throws
  /// [AuthException] when the credentials are wrong or the account belongs
  /// to the other side.
  Future<SignedInUser> login({
    required String email,
    required String password,
    required UserRole role,
  });

  /// Starts a customer sign-up: the server keeps it pending and emails a
  /// one-time code. Nobody is signed in until [verifySignupOtp] succeeds.
  /// Throws [AuthException] when the email is taken.
  Future<SignupChallenge> registerUser({
    required String fullName,
    required String email,
    required String password,
  });

  /// Checks the sign-up code; on success the account exists and is returned
  /// signed in. Throws [OtpException] for a wrong / expired code.
  Future<SignedInUser> verifySignupOtp({
    required String email,
    required String otp,
  });

  /// Emails a fresh sign-up code (the old one stops working). Throws
  /// [OtpException] when no more codes may be sent.
  Future<SignupChallenge> resendSignupOtp(String email);

  /// App start with a saved login: confirms it with the server (refresh
  /// the tokens, reload the profile). Returns the up-to-date account, or
  /// `null` when the login is no longer valid (logged out elsewhere,
  /// password changed, account deleted) so the app signs out. Throws when
  /// the server cannot be reached; the app then keeps the saved login.
  Future<SignedInUser?> resumeSession(SignedInUser saved);

  /// Sends a one-time code to [email].
  Future<void> requestPasswordReset(String email);

  /// Checks the one-time code. Throws [AuthException] when it is wrong.
  Future<void> verifyOtp({required String email, required String otp});

  Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  });
}
