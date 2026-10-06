import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_session.dart';
import '../domain/profile_repository.dart';
import '../domain/user_profile.dart';

/// Local fixture with a fake delay. Toggle [simulateError] to see the error
/// state, [fullyPopulated] to see non-zero counts and a complete profile.
class MockProfileRepository implements ProfileRepository {
  const MockProfileRepository({
    this.simulateError = false,
    this.fullyPopulated = false,
  });

  final bool simulateError;
  final bool fullyPopulated;

  @override
  Future<UserProfile> loadProfile() async {
    await fakeDelay(300);
    if (simulateError) throw Exception('Mock error');
    return UserProfile(
      fullName: MockSession.fullName,
      city: MockSession.city,
      country: MockSession.country,
      avatarUrl: 'assets/images/profile_avatar.png',
      walletBalance: fullyPopulated ? 1250 : 0,
      wishlistCount: fullyPopulated ? 5 : 0,
      bookingCount: fullyPopulated ? 3 : 0,
      profileCompletion: fullyPopulated ? 1 : 0.6,
    );
  }
}
