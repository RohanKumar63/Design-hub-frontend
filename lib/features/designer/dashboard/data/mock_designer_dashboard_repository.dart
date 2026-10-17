import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../../../core/mock/mock_media.dart';
import '../../bookings/data/mock_designer_booking_repository.dart';
import '../domain/designer_dashboard.dart';

/// Local fixtures with a fake delay. [simulateError] shows the error state,
/// [simulateNoBookings] the empty "Upcoming Bookings" section.
class MockDesignerDashboardRepository implements DesignerDashboardRepository {
  const MockDesignerDashboardRepository({
    this.simulateError = false,
    this.simulateNoBookings = false,
  });

  final bool simulateError;
  final bool simulateNoBookings;

  static const _upcomingLimit = 5;

  @override
  Future<DesignerDashboard> loadDashboard() async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    final me = MockBackend.designer(MockBackend.currentDesignerId)!;
    final upcoming =
        MockDesignerBookingRepository.fixtures
            .where((b) => b.status.isUpcoming)
            .toList()
          ..sort((a, b) => a.startAt.compareTo(b.startAt));
    return DesignerDashboard(
      store: StoreOverview(
        name: me.name,
        tagline: me.tagline,
        bannerUrl: MockMedia.storeBanner,
      ),
      // Counted from the same data the store page shows, so creating or
      // deleting a post/reel changes these numbers too.
      stats: StoreStats(
        posts: me.posts.length,
        reels: me.reels.length,
        totalViews: me.reels.fold(0, (sum, r) => sum + r.views),
        followers: me.followerCount,
      ),
      upcomingBookings: simulateNoBookings
          ? const []
          : upcoming.take(_upcomingLimit).toList(),
    );
  }
}
