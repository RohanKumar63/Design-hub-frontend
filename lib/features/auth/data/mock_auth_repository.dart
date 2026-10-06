import '../../../core/mock/fake_delay.dart';
import '../../../core/session/user_role.dart';
import '../domain/auth_repository.dart';

/// Local stand-in with a fake delay.
/// - [simulateError]: every call fails (to see error UI).
/// - OTP `000000` is rejected as invalid; any other 6 digits is accepted.
class MockAuthRepository implements AuthRepository {
  const MockAuthRepository({this.simulateError = false});

  final bool simulateError;

  Future<void> _call() async {
    await fakeDelay();
    if (simulateError) {
      throw const AuthException('Something went wrong. Please try again.');
    }
  }

  @override
  Future<void> login({
    required String email,
    required String password,
    required UserRole role,
  }) => _call();

  @override
  Future<void> requestPasswordReset(String email) => _call();

  @override
  Future<void> verifyOtp({required String email, required String otp}) async {
    await _call();
    if (otp == '000000') {
      throw const AuthException('That OTP is incorrect. Please try again.');
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) => _call();
}
