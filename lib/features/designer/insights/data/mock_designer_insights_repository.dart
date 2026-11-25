import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../content/presentation/widgets/content_actions.dart'
    show ContentKind;
import '../../bookings/data/mock_designer_booking_repository.dart';
import '../domain/insights.dart';

/// Numbers built from the signed-in designer's real mock posts, reels and
/// bookings, so they agree with the dashboard. Deterministic (no random), so
/// a screen shows the same numbers every time.
class MockDesignerInsightsRepository implements DesignerInsightsRepository {
  const MockDesignerInsightsRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;

  /// No analytics yet (production until the server has an endpoint):
  /// zeros and no top content.
  final bool simulateEmpty;

  MockDesigner? get _store =>
      MockBackend.designer(MockBackend.currentDesignerId) ??
      MockBackend.designers.firstOrNull;

  @override
  Future<StoreAnalytics> loadAnalytics(AnalyticsPeriod period) async {
    await fakeDelay(500);
    if (simulateError) throw Exception('Mock error');
    final d = _store;
    if (simulateEmpty || d == null) {
      return StoreAnalytics(
        period: period,
        profileViews: 0,
        contentViews: 0,
        newFollowers: 0,
        bookings: 0,
        directionRequests: 0,
        dailyViews: List.filled(period.days.clamp(7, 30), 0),
        topContent: const [],
        changePercent: 0,
      );
    }
    final reelViews = d.reels.fold<int>(0, (s, r) => s + r.views);
    final postLikes = d.posts.fold<int>(0, (s, p) => s + p.likeCount);
    final share = period.days / 90;
    final daily = [
      for (var i = 0; i < period.days.clamp(7, 30); i++)
        120 + (i * 37 + d.name.length * 11) % 160,
    ];
    final profileViews =
        (daily.fold<int>(0, (s, v) => s + v) * period.days / daily.length)
            .round();
    final bookings = MockDesignerBookingRepository.fixtures
        .where(
          (b) => b.bookedAt.isAfter(
            DateTime.now().subtract(Duration(days: period.days)),
          ),
        )
        .length;
    final top = [
      for (final r in d.reels)
        ContentPerformance(
          id: r.id,
          kind: ContentKind.reel,
          title: r.title,
          views: r.views,
          likes: r.likes,
          coverUrl: r.thumbnailUrl,
        ),
      for (final p in d.posts.take(6))
        ContentPerformance(
          id: p.id,
          kind: ContentKind.post,
          title: p.title,
          views: p.likeCount * 6,
          likes: p.likeCount,
          coverUrl: p.mediaUrls.firstOrNull,
        ),
    ]..sort((a, b) => b.views.compareTo(a.views));
    return StoreAnalytics(
      period: period,
      profileViews: profileViews,
      contentViews: ((reelViews + postLikes * 6) * share).round(),
      newFollowers: (d.followerCount * 0.04 * share).round(),
      bookings: bookings,
      directionRequests: (profileViews * 0.03).round(),
      dailyViews: daily,
      topContent: top.take(5).toList(),
      changePercent: 8 + period.days % 9,
    );
  }

  @override
  Future<ContentInsights?> loadContentInsights(
    ContentKind kind,
    String id,
  ) async {
    await fakeDelay(400);
    if (simulateError) throw Exception('Mock error');
    final d = _store;
    // No per-post insights without data (production).
    if (simulateEmpty || d == null) return null;
    late final String title;
    late final int views;
    late final int likes;
    String? cover;
    if (kind == ContentKind.reel) {
      final r = d.reels.where((r) => r.id == id).firstOrNull;
      if (r == null) return null;
      title = r.title;
      views = r.views;
      likes = r.likes;
      cover = r.thumbnailUrl;
    } else {
      final p = d.posts.where((p) => p.id == id).firstOrNull;
      if (p == null) return null;
      title = p.title;
      likes = p.likeCount;
      views = p.likeCount * 6 + 40;
      cover = p.mediaUrls.firstOrNull;
    }
    return ContentInsights(
      title: title,
      kind: kind,
      views: views,
      reach: (views * 0.72).round(),
      likes: likes,
      comments: (likes * 0.06).round(),
      saves: (likes * 0.12).round(),
      shares: (likes * 0.04).round(),
      followersGained: (views * 0.006).round(),
      topCities: [
        (city: d.city, percent: 46),
        (city: 'Mumbai', percent: 21),
        (city: 'Delhi', percent: 17),
        (city: 'Hyderabad', percent: 9),
      ],
      coverUrl: cover,
    );
  }
}
