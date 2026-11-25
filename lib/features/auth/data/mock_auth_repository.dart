import '../../../core/config/auth_config.dart';
import '../../../core/mock/fake_delay.dart';
import '../../../core/mock/mock_accounts.dart';
import '../../../core/session/session.dart';
import '../../../core/session/user_role.dart';
import '../domain/auth_repository.dart';

/// Local stand-in with a fake delay.
/// - Login accepts only the test accounts in [MockAccounts]
///   (user@designhub.test / User@1234, designer@designhub.test /
///   Designer@1234). pending@designhub.test is a designer under review:
///   its first login is refused with [AccountUnderReviewException], the
///   next one (Check Status on the status page) is let in, as if the team
///   approved it meanwhile.
/// - [simulateError]: every call fails (to see error UI).
/// - OTP `000000` is rejected as invalid; any other 6 digits is accepted
///   (password reset and sign-up). Sign-up codes also follow the real
///   limits in [AuthConfig]: expiry, wrong-code tries and resends.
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
    if (account == MockAccounts.pendingDesigner &&
        _reviewLogins.add(account.email)) {
      throw const AccountUnderReviewException();
    }
    return account.user;
  }

  /// A code the mock always accepts (shown by the test-mode hint).
  static const String testCode = '123456';

  /// Sign-ups waiting for their code, by email (the "server" side).
  static final Map<String, _PendingSignup> _pending = {};

  /// Forgets every pending sign-up (tests).
  static void reset() {
    _pending.clear();
    _reviewLogins.clear();
  }

  /// Under-review accounts already refused once (the next login passes).
  static final Set<String> _reviewLogins = {};

  /// The mock's clock, so tests can move time forward.
  static DateTime Function() clock = DateTime.now;

  static String _key(String email) => email.trim().toLowerCase();

  SignupChallenge _challenge(_PendingSignup p) => SignupChallenge(
    email: p.email,
    fullName: p.fullName,
    expiresAt: p.sentAt.add(AuthConfig.otpValidFor),
    resendsLeft: AuthConfig.otpMaxResends - p.resends,
  );

  @override
  Future<SignupChallenge> registerUser({
    required String fullName,
    required String email,
    required String password,
  }) async {
    await _call();
    if (MockAccounts.byEmail(email) != null) {
      throw const AuthException('An account with this email already exists.');
    }
    // The real server stores the (hashed) password with the pending
    // sign-up and emails the code; the app keeps neither.
    final p = _pending[_key(email)] = _PendingSignup(
      email: _key(email),
      fullName: fullName.trim(),
      sentAt: clock(),
    );
    return _challenge(p);
  }

  @override
  Future<SignedInUser> verifySignupOtp({
    required String email,
    required String otp,
  }) async {
    await _call();
    final p = _pending[_key(email)];
    if (p == null) {
      throw const OtpException(
        'This sign-up has expired. Please sign up again.',
        mustRestart: true,
      );
    }
    if (clock().isAfter(p.sentAt.add(AuthConfig.otpValidFor))) {
      throw const OtpException(
        'This code has expired. Tap "Resend code" for a new one.',
        attemptsLeft: 0,
      );
    }
    // Mock rule: any 6 digits except 000000 is the right code.
    if (otp.length != AuthConfig.otpLength || otp == '000000') {
      p.attempts++;
      final left = AuthConfig.otpMaxAttempts - p.attempts;
      if (left <= 0) {
        _pending.remove(_key(email));
        throw const OtpException(
          'Too many wrong codes. Please sign up again.',
          attemptsLeft: 0,
          mustRestart: true,
        );
      }
      throw OtpException(
        'That code is incorrect. $left ${left == 1 ? 'try' : 'tries'} left.',
        attemptsLeft: left,
      );
    }
    _pending.remove(_key(email));
    return SignedInUser(
      id: 'user-${p.email.hashCode.abs()}',
      role: UserRole.user,
      fullName: p.fullName,
      email: p.email,
      city: 'Bangalore',
    );
  }

  @override
  Future<SignupChallenge> resendSignupOtp(String email) async {
    await _call();
    final p = _pending[_key(email)];
    if (p == null) {
      throw const OtpException(
        'This sign-up has expired. Please sign up again.',
        mustRestart: true,
      );
    }
    if (p.resends >= AuthConfig.otpMaxResends) {
      throw const OtpException(
        'Too many codes requested. Please try again later.',
      );
    }
    // A new code replaces the old one: fresh expiry and fresh tries.
    p
      ..resends += 1
      ..attempts = 0
      ..sentAt = clock();
    return _challenge(p);
  }

  /// A test account comes back with its current details; a mock sign-up
  /// (not kept by the mock "server") stays as saved.
  @override
  Future<SignedInUser?> resumeSession(SignedInUser saved) async {
    await fakeDelay(150);
    return MockAccounts.byEmail(saved.email)?.user ?? saved;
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

/// One sign-up waiting for its code.
class _PendingSignup {
  _PendingSignup({
    required this.email,
    required this.fullName,
    required this.sentAt,
  });

  final String email;
  final String fullName;
  DateTime sentAt;
  int attempts = 0;
  int resends = 0;
}
