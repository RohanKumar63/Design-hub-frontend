import '../../../../core/mock/fake_delay.dart';
import '../../../../core/session/session.dart';
import '../../account/data/mock_user_account_repository.dart';
import '../../rewards/data/mock_rewards_repository.dart';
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
    final details = await const MockUserAccountRepository().loadDetails();
    return UserProfile(
      fullName: details.fullName,
      email: details.email,
      city: details.city,
      country: Session.country,
      avatarUrl: details.avatarUrl,
      walletBalance: fullyPopulated ? 1250 : 0,
      wishlistCount: fullyPopulated ? 5 : 0,
      // Same coins as the Coins page.
      coinBalance: MockRewardsRepository.summaryFor(
        profileDone: details.completion >= 1,
      ).balance,
      // Counted from the details the user has filled in.
      profileCompletion: fullyPopulated ? 1 : details.completion,
    );
  }
}
