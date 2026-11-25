import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_accounts.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../../../core/mock/mock_media.dart';
import '../../../../core/session/session.dart';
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

  static const _upcomingLimit = 3;

  /// Bookings in earlier months (oldest first), as the server's history
  /// would report them; this month is counted from the booking fixtures.
  static const _pastMonths = [2, 3, 3, 4, 5, 5, 6, 6, 7, 5];

  /// Admin-managed carousel slides: tips, the same for every designer (not store data).
  static const promos = [
    DashboardPromo(
      id: 'showcase',
      title: 'Showcase\nYour Latest Collection',
      subtitle: 'Share new designs, upcoming collections and behind the scenes moments.',
      buttonLabel: 'Create Post',
      action: DashboardAction.createPost,
      imageUrl: MockMedia.serviceBlouseForm,
    ),
    DashboardPromo(
      id: 'reel',
      title: 'Bring Your Designs\nto Life',
      subtitle: 'Short reels reach more clients than photos alone.',
      buttonLabel: 'Create Reel',
      action: DashboardAction.createReel,
      imageUrl: MockMedia.posterBridalLook,
    ),
    DashboardPromo(
      id: 'availability',
      title: 'Keep Your\nCalendar Open',
      subtitle: 'Add the days you are free so clients can book a visit.',
      buttonLabel: 'Set Availability',
      action: DashboardAction.availability,
      imageUrl: MockMedia.shopInterior,
    ),
    DashboardPromo(
      id: 'services',
      title: 'Refresh\nYour Collections',
      subtitle: 'Update prices and photos for the season ahead.',
      buttonLabel: 'Manage Collections',
      action: DashboardAction.services,
      imageUrl: MockMedia.collectionFestive,
    ),
  ];

  static const tip = DashboardPromo(
    id: 'grow',
    title: 'Grow Your Designer Brand',
    subtitle:
        'Reach more clients, showcase your work and get featured on Flaunze.',
    buttonLabel: 'Explore Tips',
    action: DashboardAction.tips,
    imageUrl: MockMedia.featured2,
  );

  @override
  Future<DesignerDashboard> loadDashboard() async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    final me = MockBackend.designer(MockBackend.currentDesignerId)!;
    final bookings = MockDesignerBookingRepository.fixtures;
    final upcoming = bookings.where((b) => b.status.isUpcoming).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    final now = MockDesignerBookingRepository.clock();
    final thisMonth = bookings
        .where(
          (b) => b.startAt.year == now.year && b.startAt.month == now.month,
        )
        .length;
    final owner =
        (Session.user?.designerId != null
                ? Session.user!
                : MockAccounts.designer.user)
            .fullName;
    return DesignerDashboard(
      store: StoreOverview(
        name: me.name,
        tagline: me.tagline,
        bannerUrl: MockMedia.storeBanner,
        ownerFirstName: owner.trim().split(RegExp(r'\s+')).first,
        isVerified: me.isVerified,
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
      promos: promos,
      tip: tip,
      trend: BookingTrend(
        thisMonth: thisMonth,
        lastMonth: _pastMonths.last,
        recentMonths: [..._pastMonths, thisMonth],
      ),
    );
  }
}
