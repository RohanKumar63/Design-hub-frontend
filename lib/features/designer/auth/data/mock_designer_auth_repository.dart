import '../../../../core/mock/fake_delay.dart';
import '../../../auth/domain/auth_repository.dart';
import '../domain/designer_auth_repository.dart';

/// Local stand-in with a fake delay.
/// - [simulateError]: every call fails.
/// - [status]: what the first [loadVerificationStatus] returns (flip to
///   `approved` to open straight on the approved screen).
/// - [approveOnRecheck]: later calls ("Check Status") return `approved`, so
///   the under review → approved flow can be tried without a backend.
class MockDesignerAuthRepository implements DesignerAuthRepository {
  const MockDesignerAuthRepository({
    this.simulateError = false,
    this.status = VerificationStatus.underReview,
    this.approveOnRecheck = true,
  });

  final bool simulateError;
  final VerificationStatus status;
  final bool approveOnRecheck;

  static int _statusCalls = 0;

  /// Starts the "first call vs. recheck" sequence again (tests).
  static void resetStatusCalls() => _statusCalls = 0;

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
    final isRecheck = _statusCalls++ > 0;
    return isRecheck && approveOnRecheck ? VerificationStatus.approved : status;
  }
}
