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
      final json =
          await _api.post(
                '/api/auth/designer/register',
                auth: false,
                body: {
                  'fullName': r.fullName,
                  'email': r.email,
                  'password': r.password,
                  'confirmPassword': r.password,
                  'businessName': r.brandName,
                  'category': r.category,
                  'gstNumber': r.gstNumber,
                  'address': r.address,
                },
              )
              as Map<String, dynamic>;
      final email = (json['email'] as String?) ?? r.email;
      final entry = (form: r, token: json['registrationToken'] as String);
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
