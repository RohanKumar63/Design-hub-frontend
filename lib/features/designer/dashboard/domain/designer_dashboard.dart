import '../../bookings/domain/designer_booking.dart';

/// Store card at the top of the dashboard.
class StoreOverview {
  const StoreOverview({
    required this.name,
    required this.tagline,
    required this.bannerUrl,
  });

  final String name;
  final String? tagline;

  /// Banner photo URL from the backend (mock uses an asset path).
  final String? bannerUrl;
}

/// Raw store counters; the UI turns them into "128K" etc.
class StoreStats {
  const StoreStats({
    required this.posts,
    required this.reels,
    required this.totalViews,
    required this.followers,
  });

  final int posts;
  final int reels;
  final int totalViews;
  final int followers;
}

/// Everything the dashboard shows, in one response.
class DesignerDashboard {
  const DesignerDashboard({
    required this.store,
    required this.stats,
    required this.upcomingBookings,
  });

  final StoreOverview store;
  final StoreStats stats;

  /// Next few bookings, soonest first (the backend decides how many).
  final List<DesignerBooking> upcomingBookings;
}

abstract interface class DesignerDashboardRepository {
  Future<DesignerDashboard> loadDashboard();
}
