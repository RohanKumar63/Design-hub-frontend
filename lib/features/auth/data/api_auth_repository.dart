import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

import '../../../core/network/api_client.dart';
import '../../../core/session/session.dart';
import '../../../core/session/session_store.dart';
import '../../../core/session/user_role.dart';
import '../domain/auth_repository.dart';
import '../../../core/utils/names.dart';

/// Sign-in, sign-up and password recovery against `/api/auth`.
///
/// How the backend differs from the app's flow, and what this class does:
/// - Customer sign-up: `/register` → code → `/verify-email` creates the
///   account but does not sign in, so this class logs in right after with
///   the password from the sign-up form. The password stays in memory only,
///   until the code is verified.
/// - There is no "resend code" endpoint: a resend registers again with the
///   same details (a new code and `registrationToken`).
/// - Password reset: [verifyOtp] calls `POST /api/auth/forgot-password/verify-otp`
///   before advancing to [ResetPasswordScreen] (falling back to format-only
///   check while that route returns 404, in which case [resetPassword] checks
///   the code).
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._api);

  final ApiClient _api;

  /// Sign-ups waiting for their code, by email (memory only).
  final _pending = <String, _PendingSignup>{};

  static String _key(String email) => email.trim().toLowerCase();

  static String _deviceName() {
    if (kIsWeb) return 'Web Browser';
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'iPhone',
      TargetPlatform.android => 'Android Phone',
      TargetPlatform.windows => 'Windows PC',
      TargetPlatform.macOS => 'Mac',
      TargetPlatform.linux => 'Linux PC',
      TargetPlatform.fuchsia => 'Mobile App',
    };
  }

  /// HTTP header values must be ASCII; drop anything outside printable ASCII.
  static String? _asciiHeader(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    for (var i = 0; i < trimmed.length; i++) {
      final c = trimmed.codeUnitAt(i);
      if (c < 0x20 || c > 0x7E) return null;
    }
    return trimmed;
  }

  @override
  Future<SignedInUser> login({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final path = role == UserRole.designer
        ? '/api/auth/designer/login'
        : '/api/auth/login';
    final deviceLocation = _asciiHeader(Session.city);
    final (json, refresh) = await _call(
      () => _api.postForSession(
        path,
        {
          'email': email.trim(),
          'password': password,
        },
        headers: {
          'X-Device-Name': _deviceName(),
          if (deviceLocation != null) 'X-Device-Location': deviceLocation,
        },
      ),
      underReview: role == UserRole.designer,
    );
    final access = json['accessToken'];
    final user = json['user'];
    final deletionCancelled = json['deletionCancelled'] == true;
    final reactivated = json['reactivated'] == true;
    if (access is! String || access.isEmpty || user is! Map<String, dynamic>) {
      throw const AuthException(
        'The server sent an unexpected answer. Please try again.',
      );
    }
    final signedIn = await _withCity(
      _user(
        user,
        fallbackRole: role,
        deletionCancelled: deletionCancelled,
        
        reactivated: reactivated,
      ),
      access,
    );
    if (signedIn.role != role) {
      throw AuthException(
        role == UserRole.designer
            ? 'This is a customer account. Use the customer login.'
            : 'This is a designer account. Use the designer login.',
      );
    }
    // The login screen calls Session.signIn(user); it takes these.
    Session.stageTokens(
      AuthTokens(accessToken: access, refreshToken: refresh ?? ''),
    );
    return signedIn;
  }

  @override
  Future<SignupChallenge> registerUser({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final pending = _PendingSignup(
      fullName: fullName.trim(),
      email: email.trim(),
      password: password,
    );
    return _register(pending);
  }

  Future<SignupChallenge> _register(_PendingSignup p) async {
    final json = await _call(
      () => _api.post(
        '/api/auth/register',
        auth: false,
        body: {
          'fullName': p.fullName,
          'email': p.email,
          'password': p.password,
        },
      ),
    ) as Map<String, dynamic>;
    p.registrationToken = json['registrationToken'] as String?;
    // The server may store the address normalised (Gmail dots removed).
    final email = (json['email'] as String?) ?? p.email;
    _pending[_key(p.email)] = p;
    _pending[_key(email)] = p;
    final minutes = (json['expiresInMinutes'] as num?)?.toInt() ?? 10;
    return SignupChallenge(
      email: email,
      fullName: p.fullName,
      expiresAt: DateTime.now().add(Duration(minutes: minutes)),
    );
  }

  @override
  Future<SignedInUser> verifySignupOtp({
    required String email,
    required String otp,
  }) async {
    final p = _pending[_key(email)];
    if (p == null || p.registrationToken == null) {
      throw const OtpException(
        'This sign-up has expired. Please sign up again.',
        mustRestart: true,
      );
    }
    await verifyEmail(email: email, otp: otp, token: p.registrationToken!);
    _pending.removeWhere((_, v) => identical(v, p));
    // Verified: the account exists. Sign in with the details just used.
    return login(email: email, password: p.password, role: UserRole.user);
  }

  /// `POST /api/auth/verify-email` (customers and designers).
  Future<void> verifyEmail({
    required String email,
    required String otp,
    required String token,
  }) async {
    try {
      await _api.post(
        '/api/auth/verify-email',
        auth: false,
        body: {'email': email, 'otp': otp, 'registrationToken': token},
      );
    } on ApiException catch (e) {
      if (e.status == 400 || e.status == 401 || e.status == 409) {
        throw OtpException(
          e.message,
          mustRestart: _mustRestartOtp(e.message),
        );
      }
      throw AuthException(e.message);
    }
  }

  /// Only lock the OTP screen and force restarting sign-up when the pending
  /// registration is truly gone (e.g. max attempts exceeded or sign-up again).
  /// A wrong-code message such as "Invalid or expired OTP" must let the user
  /// keep retrying.
  static bool _mustRestartOtp(String message) {
    final m = message.toLowerCase();
    if (m.contains('restart') ||
        m.contains('sign up again') ||
        m.contains('signup again') ||
        m.contains('too many') ||
        m.contains('exceeded') ||
        m.contains('no pending') ||
        m.contains('locked')) {
      return true;
    }
    if (m.contains('invalid')) return false;
    return m.contains('expired session');
  }

  @override
  Future<SignupChallenge> resendSignupOtp(String email) async {
    final p = _pending[_key(email)];
    if (p == null) {
      throw const OtpException(
        'This sign-up has expired. Please sign up again.',
        mustRestart: true,
      );
    }
    return _register(p);
  }

  @override
  Future<SignedInUser?> resumeSession(SignedInUser saved) async {
    // Throws ApiException when offline: the app keeps the saved login.
    final tokens = await _api.refreshTokens(Session.refreshToken);
    if (tokens == null) return null;
    Session.updateTokens(tokens);
    final path = saved.role == UserRole.designer
        ? '/api/auth/designer/me'
        : '/api/auth/me';
    try {
      final json = await _api.get(path) as Map<String, dynamic>;
      final fresh = _user(
        json['user'] as Map<String, dynamic>,
        fallbackRole: saved.role,
      );
      return saved.copyWith(fullName: fresh.fullName, email: fresh.email);
    } on ApiException catch (e) {
      if (e.status == 401 || e.status == 403) return null;
      rethrow;
    }
  }

  @override
  Future<void> requestPasswordReset(String email) => _call(
    () => _api.post(
      '/api/auth/forgot-password/request-otp',
      auth: false,
      body: {'email': email.trim()},
    ),
  );

  @override
  Future<void> verifyOtp({required String email, required String otp}) async {
    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      throw const AuthException('Enter the 6-digit code from your email.');
    }
    try {
      await _api.post(
        '/api/auth/forgot-password/verify-otp',
        auth: false,
        body: {'email': email.trim(), 'otp': otp},
      );
    } on ApiException catch (e) {
      // Backend compatibility: if the separate verify-otp route is not
      // deployed yet (404), the server verifies the code in resetPassword.
      if (e.status == 404) return;
      throw AuthException(e.message);
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) => _call(
    () => _api.post(
      '/api/auth/forgot-password/reset-password',
      auth: false,
      body: {
        'email': email.trim(),
        'otp': otp,
        'newPassword': newPassword,
        'confirmPassword': newPassword,
      },
    ),
  );

  /// Customers: their city from `GET /api/profile` (empty until Profile
  /// Setup saves one). Never fails the login.
  Future<SignedInUser> _withCity(SignedInUser user, String token) async {
    if (user.role != UserRole.user) return user;
    try {
      final json = await _api.get('/api/profile', token: token);
      final location = (json?['profile'] as Map?)?['location'] as String?;
      return location == null ? user : user.copyWith(city: location);
    } on ApiException {
      return user;
    }
  }

  static SignedInUser _user(
    Map<String, dynamic> json, {
    required UserRole fallbackRole,
    bool deletionCancelled = false,
    bool reactivated = false,
  }) {
    final role = switch (json['role']) {
      'DESIGNER' => UserRole.designer,
      'USER' => UserRole.user,
      _ => fallbackRole,
    };
    final id = '${json['id']}';
    return SignedInUser(
      id: id,
      role: role,
      // An account whose name was stored as its email (sign-up details
      // skipped) has no name yet: Profile asks for one.
      fullName: realName(json['fullName'] as String?, json['email'] as String?),
      email: (json['email'] as String?) ?? '',
      city: '',
      designerId: role == UserRole.designer ? id : null,
      deletionCancelled: deletionCancelled,
      reactivated: reactivated,
    );
  }

  /// Server errors → [AuthException] with the server's message.
  /// With [underReview], a 403 whose `approvalStatus` is `PENDING` (the
  /// designer login before approval) becomes [AccountUnderReviewException].
  /// `REJECTED` and `SUSPENDED` keep the server's message on the form.
  static Future<T> _call<T>(
    Future<T> Function() call, {
    bool underReview = false,
  }) async {
    try {
      return await call();
    } on ApiException catch (e) {
      final approval = '${e.body?['approvalStatus'] ?? ''}';
      if (underReview &&
          e.status == 403 &&
          approval.toUpperCase() == 'PENDING') {
        throw AccountUnderReviewException(e.message);
      }
      throw AuthException(e.message);
    }
  }
}

class _PendingSignup {
  _PendingSignup({
    required this.fullName,
    required this.email,
    required this.password,
  });

  final String fullName;
  final String email;
  final String password;
  String? registrationToken;
}
