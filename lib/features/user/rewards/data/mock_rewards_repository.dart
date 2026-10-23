import '../../../../core/mock/fake_delay.dart';
import '../../account/data/mock_user_account_repository.dart';
import '../../bookings/data/mock_booking_repository.dart';
import '../../bookings/domain/booking.dart';
import '../domain/coins.dart';

/// Coins worked out from the same mock data the rest of the app shows: a
/// sign-up bonus, every completed booking, and the profile reward once the
/// profile is complete. [simulateError] shows the error state.
class MockRewardsRepository implements RewardsRepository {
  const MockRewardsRepository({this.simulateError = false});

  final bool simulateError;

  static const _signupBonus = 50;
  static const _perBooking = 50;
  static const _perReview = 20;
  static const _perReferral = 100;
  static const _profileReward = 25;

  @override
  Future<CoinSummary> loadCoins() async {
    await fakeDelay(300);
    if (simulateError) throw Exception('Mock error');
    final details = await const MockUserAccountRepository().loadDetails();
    return summaryFor(profileDone: details.completion >= 1);
  }

  /// The coins from the mock data, worked out at once (the Profile tile
  /// uses this so it does not wait on a second fake request).
  static CoinSummary summaryFor({required bool profileDone}) {
    final bookings = MockBookingRepository.all;
    final now = DateTime.now();

    final history = <CoinEntry>[
      for (final b in bookings)
        if (b.status == BookingStatus.completed)
          CoinEntry(
            activity: CoinActivity.booking,
            title: 'Appointment at ${b.designerName}',
            coins: _perBooking,
            date: b.endAt,
          ),
      if (profileDone)
        CoinEntry(
          activity: CoinActivity.profile,
          title: 'Profile completed',
          coins: _profileReward,
          date: now.subtract(const Duration(days: 2)),
        ),
      CoinEntry(
        activity: CoinActivity.signup,
        title: 'Welcome bonus',
        coins: _signupBonus,
        date: now.subtract(const Duration(days: 40)),
      ),
    ]..sort((a, b) => b.date.compareTo(a.date));

    return CoinSummary(
      balance: history.fold(0, (sum, e) => sum + e.coins),
      history: history,
      ways: [
        const CoinWay(
          activity: CoinActivity.booking,
          title: 'Complete a booking',
          detail: 'Visit a designer for an appointment you booked.',
          coins: _perBooking,
        ),
        const CoinWay(
          activity: CoinActivity.review,
          title: 'Write a review',
          detail: 'Share how your appointment went.',
          coins: _perReview,
        ),
        const CoinWay(
          activity: CoinActivity.referral,
          title: 'Invite a friend',
          detail: 'When they finish their first booking.',
          coins: _perReferral,
        ),
        CoinWay(
          activity: CoinActivity.profile,
          title: 'Complete your profile',
          detail: 'Add your photo, phone and city.',
          coins: _profileReward,
          done: profileDone,
        ),
      ],
    );
  }
}
