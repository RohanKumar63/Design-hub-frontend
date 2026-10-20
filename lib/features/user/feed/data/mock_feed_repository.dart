import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../following/domain/follow_repository.dart';
import '../domain/feed_models.dart';
import '../domain/feed_repository.dart';

/// Posts of every designer in [MockBackend], each pointing at its real
/// designer id. "Designers You Follow" and the Following filter come from
/// [follows], the same follow data the store page changes. Likes and saves
/// are kept in memory until the app restarts.
/// Toggle [simulateError] / [simulateEmpty] to see those states.
class MockFeedRepository implements FeedRepository {
  MockFeedRepository({
    required this.follows,
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final FollowRepository follows;
  final bool simulateError;
  final bool simulateEmpty;

  final Set<String> _liked = {};
  final Set<String> _saved = {};

  Future<void> _guard([int ms = 500]) async {
    await fakeDelay(ms);
    if (simulateError) throw Exception('Mock error');
  }

  @override
  Future<FeedPage> loadFeed(FeedFilter filter) async {
    await _guard();
    final followingIds = await follows.loadFollowing();
    final followed = [
      for (final d in MockBackend.designers)
        if (followingIds.contains(d.id))
          FollowedDesigner(id: d.id, handle: d.handle, avatarUrl: d.avatarUrl),
    ];
    if (simulateEmpty) return FeedPage(followed: followed, posts: const []);

    final all = _posts(MockBackend.designers);

    final posts = switch (filter) {
      FeedFilter.forYou => all,
      FeedFilter.following =>
        all.where((p) => followingIds.contains(p.designerId)).toList(),
      FeedFilter.trending => [
        ...all,
      ]..sort((a, b) => b.likeCount.compareTo(a.likeCount)),
      _ =>
        all
            .where(
              (p) => p.tags.any(
                (t) => t.toLowerCase() == filter.label.toLowerCase(),
              ),
            )
            .toList(),
    };
    return FeedPage(followed: followed, posts: posts);
  }

  @override
  Future<List<FeedPost>> loadDesignerPosts(String designerId) async {
    await _guard();
    if (simulateEmpty) return const [];
    // Pinned posts first, then newest first.
    final posts = _posts([?MockBackend.designer(designerId)]);
    return [
      ...posts.where((p) => p.isPinned),
      ...posts.where((p) => !p.isPinned),
    ];
  }

  /// Posts of [designers], newest first, with this session's likes/saves.
  List<FeedPost> _posts(List<MockDesigner> designers) {
    final now = DateTime.now();
    return [
      for (final d in designers)
        for (final p in d.posts)
          FeedPost(
            id: p.id,
            designerId: d.id,
            handle: d.handle,
            avatarUrl: d.avatarUrl,
            createdAt: now.subtract(Duration(hours: p.hoursAgo)),
            mediaUrls: p.mediaUrls,
            mediaAspectRatio: p.aspectRatio,
            likeCount: p.likeCount + (_liked.contains(p.id) ? 1 : 0),
            title: p.title,
            caption: p.caption,
            tags: p.tags,
            liked: _liked.contains(p.id),
            saved: _saved.contains(p.id),
            isPinned: MockBackend.pinnedPostIds.contains(p.id),
          ),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> setLiked(String postId, {required bool liked}) async {
    await _guard(200);
    liked ? _liked.add(postId) : _liked.remove(postId);
  }

  @override
  Future<void> setSaved(String postId, {required bool saved}) async {
    await _guard(200);
    saved ? _saved.add(postId) : _saved.remove(postId);
  }

  /// Reports sent in this session (read by tests / a future admin mock).
  static final List<({String postId, String reason})> reports = [];

  @override
  Future<void> reportPost(String postId, String reason) async {
    await _guard(400);
    reports.add((postId: postId, reason: reason));
  }
}
