import '../../../../core/mock/fake_delay.dart';
import '../../../auth/domain/auth_repository.dart';
import '../domain/designer_auth_repository.dart';

/// Local stand-in with a fake delay.
/// - [simulateError]: every call fails.
/// - [status]: what [loadVerificationStatus] returns (flip to `approved` to
///   see the approved screen).
class MockDesignerAuthRepository implements DesignerAuthRepository {
  const MockDesignerAuthRepository({
    this.simulateError = false,
    this.status = VerificationStatus.underReview,
  });

  final bool simulateError;
  final VerificationStatus status;

  @override
  Future<void> register(DesignerRegistration registration) async {
    await fakeDelay();
    if (simulateError) {
      throw const AuthException('Something went wrong. Please try again.');
    }
  }

  @override
  Future<VerificationStatus> loadVerificationStatus() async {
    await fakeDelay(200);
    if (simulateError) throw Exception('Mock error');
    return status;
  }
}
