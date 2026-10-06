import '../../../core/session/user_role.dart';

/// Thrown with a message that is safe to show to the user.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Password-recovery calls. The mock is swapped for a real data source later
/// without touching the screens.
abstract interface class AuthRepository {
  /// Signs in. Throws [AuthException] when the credentials are rejected.
  Future<void> login({
    required String email,
    required String password,
    required UserRole role,
  });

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
