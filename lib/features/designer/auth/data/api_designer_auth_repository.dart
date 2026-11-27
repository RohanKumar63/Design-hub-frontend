import '../../../../core/network/api_client.dart';
import '../../../../core/session/user_role.dart';
import '../../../auth/data/api_auth_repository.dart';
import '../../../auth/domain/auth_repository.dart';
import '../domain/designer_auth_repository.dart';

/// Designer sign-up against `/api/auth/designer/register`: the server
/// emails a code (verified with `/api/auth/verify-email`), then the account
/// waits for admin approval. A designer can log in only once approved; the
/// login answers 403 with the review status before that.
class ApiDesignerAuthRepository implements DesignerAuthRepository {
  ApiDesignerAuthRepository(this._api, this._auth);

  final ApiClient _api;

  /// Shares `verify-email` with the customer sign-up.
  final ApiAuthRepository _auth;

  /// Sign-ups waiting for their code, by email (memory only; the password
  /// is needed again when a new code is requested).
  final _pending = <String, ({DesignerRegistration form, String token})>{};

  static String _key(String email) => email.trim().toLowerCase();

  @override
  Future<SignupChallenge?> register(DesignerRegistration r) async {
    try {
      // The body of the backend's registration guide (2026-11-14). The
      // phone is not in it (the server refuses `phoneNumber`): it stays on
      // the phone for store setup (`SignupDetailsStore`).
      final body = <String, Object>{
        'fullName': r.fullName,
        'email': r.email,
        'password': r.password,
        'confirmPassword': r.password,
        'businessName': r.brandName,
        'category': r.category,
        'gstNumber': r.gstNumber,
        'address': r.address,
        'location': r.location,
        'latitude': ?r.latitude,
        'longitude': ?r.longitude,
      };
      // A server running older code refuses fields it does not know with
      // "Only designer signup fields are allowed" (without naming them).
      // The sign-up is then sent again without the newest extras, one
      // group at a time, so it works on the old and the new server.
      const droppable = [
        ['latitude', 'longitude'],
        ['location'],
        ['confirmPassword'],
      ];
      Future<Map<String, dynamic>> send() async => await _api.post(
        '/api/auth/designer/register',
        auth: false,
        body: body,
      ) as Map<String, dynamic>;
      Map<String, dynamic>? json;
      for (var i = 0; json == null; i++) {
        try {
          json = await send();
        } on ApiException catch (e) {
          if (!rejectsField(e) || i >= droppable.length) rethrow;
          droppable[i].forEach(body.remove);
        }
      }
      final email = (json['email'] as String?) ?? r.email;
      final token = json['registrationToken'];
      if (token is! String || token.isEmpty) {
        throw const AuthException(
          'The server sent an unexpected answer. Please try again.',
        );
      }
      final entry = (form: r, token: token);
      _pending[_key(r.email)] = entry;
      _pending[_key(email)] = entry;
      final minutes = (json['expiresInMinutes'] as num?)?.toInt() ?? 10;
      return SignupChallenge(
        email: email,
        fullName: r.fullName,
        expiresAt: DateTime.now().add(Duration(minutes: minutes)),
        role: UserRole.designer,
      );
    } on ApiException catch (e) {
      throw AuthException(e.message);
    }
  }

  /// A 400 / 422 about a field the server does not take (public for
  /// tests), e.g. "Only designer signup fields are allowed",
  /// "\"phoneNumber\" is not allowed", "Unknown field".
  static bool rejectsField(ApiException e) {
    if (e.status != 400 && e.status != 422) return false;
    final m = e.message.toLowerCase();
    return m.contains('phone') ||
        m.contains('not allowed') ||
        m.contains('unknown field') ||
        (m.contains('allowed') && m.contains('field'));
  }

  @override
  Future<void> verifyEmail({required String email, required String otp}) async {
    final p = _pending[_key(email)];
    if (p == null) {
      throw const OtpException(
        'This sign-up has expired. Please sign up again.',
        mustRestart: true,
      );
    }
    await _auth.verifyEmail(email: email, otp: otp, token: p.token);
    _pending.removeWhere((_, v) => identical(v, p));
  }

  @override
  Future<SignupChallenge> resendCode(String email) async {
    final p = _pending[_key(email)];
    if (p == null) {
      throw const OtpException(
        'This sign-up has expired. Please sign up again.',
        mustRestart: true,
      );
    }
    return (await register(p.form))!;
  }

  /// The backend has no status call before login; approval shows when the
  /// designer logs in (403 + `approvalStatus` until approved).
  @override
  Future<VerificationStatus> loadVerificationStatus() async =>
      VerificationStatus.underReview;
}
