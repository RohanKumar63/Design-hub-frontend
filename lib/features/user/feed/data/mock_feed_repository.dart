import '../../../../core/mock/fake_delay.dart';
import '../domain/feed_models.dart';
import '../domain/feed_repository.dart';

/// Local fixtures with a fake delay. Toggle [simulateError] / [simulateEmpty]
/// to see the error and empty states.
class MockFeedRepository implements FeedRepository {
  const MockFeedRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  static const _followed = [
    FollowedDesigner(
      id: 'f1',
      handle: 'stylebyneha',
      avatarUrl: 'assets/mock/feed_designer_neha.png',
    ),
    FollowedDesigner(
      id: 'f2',
      handle: 'aayra.designs',
      avatarUrl: 'assets/mock/feed_designer_aayra.png',
    ),
    FollowedDesigner(
      id: 'f3',
      handle: 'meher.studio',
      avatarUrl: 'assets/mock/feed_designer_meher.png',
    ),
    FollowedDesigner(
      id: 'f4',
      handle: 'houseofsana',
      avatarUrl: 'assets/mock/feed_designer_sana.png',
    ),
  ];

  // Only two pictures are bundled, so each is repeated to give the carousel
  // its 4 / 5 pages. Not const: dates are relative to now.
  static List<FeedPost> _posts() {
    final now = DateTime.now();
    return [
      FeedPost(
        id: 'p1',
        designerId: 'f1',
        handle: 'stylebyneha',
        avatarUrl: 'assets/mock/feed_author_neha.png',
        createdAt: now.subtract(const Duration(hours: 2)),
        mediaUrls: List.filled(5, 'assets/mock/feed_post_bridal.png'),
        mediaAspectRatio: 390 / 216,
        likeCount: 1200,
        title: 'Pastel Elegance',
        caption: 'A hand-embroidered lehenga for your special days 🍃',
        tags: const ['Bridal', 'Lehenga', 'Handwork'],
      ),
      FeedPost(
        id: 'p2',
        designerId: 'f2',
        handle: 'aayra.designs',
        avatarUrl: 'assets/mock/feed_author_aayra.png',
        createdAt: now.subtract(const Duration(hours: 5)),
        mediaUrls: List.filled(4, 'assets/mock/feed_post_atelier.png'),
        mediaAspectRatio: 390 / 252,
        likeCount: 860,
        title: 'Atelier Moments',
        caption: 'Draped in tradition, tailored for today.',
        tags: const ['Festive', 'Couture'],
      ),
    ];
  }

  @override
  Future<FeedPage> loadFeed(FeedFilter filter) async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    if (simulateEmpty) return const FeedPage(followed: _followed, posts: []);
    final posts = _posts();
    final shown = switch (filter) {
      FeedFilter.forYou || FeedFilter.following || FeedFilter.trending => posts,
      _ =>
        posts
            .where(
              (p) => p.tags.any(
                (t) => t.toLowerCase() == filter.label.toLowerCase(),
              ),
            )
            .toList(),
    };
    return FeedPage(followed: _followed, posts: shown);
  }
}
