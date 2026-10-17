import '../../../core/mock/fake_delay.dart';
import '../../../core/mock/mock_accounts.dart';
import '../../../core/session/session.dart';
import '../../../core/session/user_role.dart';
import '../domain/auth_repository.dart';

/// Local stand-in with a fake delay.
/// - Login accepts only the test accounts in [MockAccounts]
///   (user@designhub.test / User@1234, designer@designhub.test /
///   Designer@1234).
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

  /// Checks the fixed test logins in [MockAccounts].
  @override
  Future<SignedInUser> login({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    await _call();
    final account = MockAccounts.byEmail(email);
    if (account == null || account.password != password) {
      throw const AuthException('Incorrect email or password.');
    }
    if (account.user.role != role) {
      throw AuthException(
        role == UserRole.designer
            ? 'This is a customer account. Use the customer login.'
            : 'This is a designer account. Use the designer login.',
      );
    }
    return account.user;
  }

  @override
  Future<SignedInUser> registerUser({
    required String fullName,
    required String email,
    required String password,
  }) async {
    await _call();
    if (MockAccounts.byEmail(email) != null) {
      throw const AuthException('An account with this email already exists.');
    }
    return SignedInUser(
      id: 'user-${email.hashCode.abs()}',
      role: UserRole.user,
      fullName: fullName,
      email: email.trim().toLowerCase(),
      city: 'Bangalore',
    );
  }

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
