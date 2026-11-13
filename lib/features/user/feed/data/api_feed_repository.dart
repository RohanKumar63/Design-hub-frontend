import '../../../designer/content/data/api_store_posts.dart';
import '../domain/feed_models.dart';
import 'mock_feed_repository.dart';

/// Feed against the server. Connected: a store's Post tab
/// ([loadDesignerPosts]: the designer's picture posts from
/// [ApiStorePosts]; video posts are reels and show under Reels).
///
/// The Feed page itself (followed designers' posts), likes, saves and
/// reports have no server route yet and start empty (never sample posts).
class ApiFeedRepository extends MockFeedRepository {
  ApiFeedRepository(this._posts, {required super.follows})
    : super(simulateEmpty: true);

  final ApiStorePosts _posts;

  @override
  Future<List<FeedPost>> loadDesignerPosts(String designerId) async {
    final rows = await _posts.load(designerId);
    final name = ApiStorePosts.isOwn(designerId)
        ? await _posts.ownStoreName()
        : '';
    return [
      for (final r in rows)
        if (!r.isReel && r.imageUrls.isNotEmpty)
          FeedPost(
            id: r.id,
            designerId: r.designerId,
            handle: ApiStorePosts.handleOf(name),
            avatarUrl: null,
            createdAt: r.createdAt,
            mediaUrls: r.imageUrls,
            // The server does not send picture sizes: square, like the grid.
            mediaAspectRatio: 1,
            likeCount: r.likeCount,
            title: '',
            caption: r.caption,
            tags: r.hashtags,
            liked: r.liked,
          ),
    ];
  }
}
