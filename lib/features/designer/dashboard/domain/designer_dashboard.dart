import '../../bookings/domain/designer_booking.dart';

/// The designer's store, for the greeting and the Store Status card.
class StoreOverview {
  const StoreOverview({
    required this.name,
    required this.tagline,
    required this.bannerUrl,
    this.ownerFirstName = '',
    this.isVerified = false,
  });

  final String name;
  final String? tagline;

  /// Banner photo URL from the backend (mock uses an asset path).
  final String? bannerUrl;

  /// "Hi Aarna," — empty shows just "Hi,".
  final String ownerFirstName;

  /// Verified badge from the server (the dashboard's Store Status card
  /// always says Verified: only approved designers get there).
  final bool isVerified;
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

/// What a promo / tip button does. The app maps each to a screen.
/// Where a slide's / tip's button goes. `services` = New Arrivals tab,
/// `portfolio` = Collection tab.
enum DashboardAction {
  createPost,
  createReel,
  availability,
  services,
  portfolio,
  bookings,
  tips,
}

/// One slide of the dashboard carousel, or the "Grow your brand" card.
/// Admin content: the backend decides the text, picture and button.
class DashboardPromo {
  const DashboardPromo({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.action,
    this.imageUrl,
  });

  final String id;

  /// May contain a line break, e.g. "Showcase\nYour Latest Collection".
  final String title;
  final String subtitle;
  final String buttonLabel;
  final DashboardAction action;
  final String? imageUrl;
}

/// "Total Bookings" card: this month's count, the change against last
/// month and a small bar chart of recent months (oldest first, the last
/// bar is this month).
class BookingTrend {
  const BookingTrend({
    required this.thisMonth,
    required this.lastMonth,
    required this.recentMonths,
  });

  final int thisMonth;
  final int lastMonth;
  final List<int> recentMonths;

  /// Rounded percent change against last month; `null` when there were no
  /// bookings last month (no meaningful percentage).
  int? get changePercent => lastMonth == 0
      ? null
      : ((thisMonth - lastMonth) * 100 / lastMonth).round();
}

/// Everything the dashboard shows, in one response.
class DesignerDashboard {
  const DesignerDashboard({
    required this.store,
    required this.stats,
    required this.upcomingBookings,
    this.promos = const [],
    this.tip,
    this.trend,
  });

  final StoreOverview store;
  final StoreStats stats;

  /// Next few bookings, soonest first (the backend decides how many).
  final List<DesignerBooking> upcomingBookings;

  /// Carousel under Quick Actions; empty hides it.
  final List<DashboardPromo> promos;

  /// "Grow Your Designer Brand" card at the bottom; `null` hides it.
  final DashboardPromo? tip;

  /// "Total Bookings" card; `null` hides it.
  final BookingTrend? trend;
}

/// The designer's store is not set up (or its publish failed): the app
/// opens store setup instead of the dashboard.
class StoreNotSetUpException implements Exception {
  const StoreNotSetUpException();
}

abstract interface class DesignerDashboardRepository {
  /// Throws [StoreNotSetUpException] while the store is not set up.
  Future<DesignerDashboard> loadDashboard();
}
