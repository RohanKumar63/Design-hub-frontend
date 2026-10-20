import '../../content/presentation/widgets/content_actions.dart'
    show ContentKind;

/// Period the analytics cover.
enum AnalyticsPeriod {
  week('7 days', 7),
  month('30 days', 30),
  quarter('90 days', 90);

  const AnalyticsPeriod(this.label, this.days);

  final String label;
  final int days;
}

/// Store performance for a period (dashboard → View Analytics).
class StoreAnalytics {
  const StoreAnalytics({
    required this.period,
    required this.profileViews,
    required this.contentViews,
    required this.newFollowers,
    required this.bookings,
    required this.directionRequests,
    required this.dailyViews,
    required this.topContent,
    required this.changePercent,
  });

  final AnalyticsPeriod period;
  final int profileViews;
  final int contentViews;
  final int newFollowers;
  final int bookings;

  /// Customers who tapped Get Directions.
  final int directionRequests;

  /// Store visits per day, oldest first (one bar each).
  final List<int> dailyViews;
  final List<ContentPerformance> topContent;

  /// Profile views compared with the previous period, e.g. 12 (= +12 %).
  final int changePercent;

  /// Bookings per 100 profile views.
  double get conversion =>
      profileViews == 0 ? 0 : bookings * 100 / profileViews;
}

class ContentPerformance {
  const ContentPerformance({
    required this.id,
    required this.kind,
    required this.title,
    required this.views,
    required this.likes,
    this.coverUrl,
  });

  final String id;
  final ContentKind kind;
  final String title;
  final int views;
  final int likes;
  final String? coverUrl;
}

/// One post or reel's numbers (… → View Insights).
class ContentInsights {
  const ContentInsights({
    required this.title,
    required this.kind,
    required this.views,
    required this.reach,
    required this.likes,
    required this.comments,
    required this.saves,
    required this.shares,
    required this.followersGained,
    required this.topCities,
    this.coverUrl,
  });

  final String title;
  final ContentKind kind;
  final int views;

  /// Different people who saw it.
  final int reach;
  final int likes;
  final int comments;
  final int saves;
  final int shares;
  final int followersGained;

  /// City → share of viewers in %.
  final List<({String city, int percent})> topCities;
  final String? coverUrl;
}

/// `GET /designer/analytics`, `GET /designer/content/{id}/insights`.
abstract interface class DesignerInsightsRepository {
  Future<StoreAnalytics> loadAnalytics(AnalyticsPeriod period);

  /// `null` when the post / reel no longer exists.
  Future<ContentInsights?> loadContentInsights(ContentKind kind, String id);
}
