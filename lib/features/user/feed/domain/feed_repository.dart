import 'feed_models.dart';

/// Source of the user's feed. The mock is swapped for the real API later
/// without touching the screens.
abstract interface class FeedRepository {
  /// Posts for [filter] plus the designers the user follows.
  Future<FeedPage> loadFeed(FeedFilter filter);

  /// One designer's posts, newest first: the Post tab of their store
  /// (`GET /designers/{id}/posts`). Same posts and like/save state as the feed.
  Future<List<FeedPost>> loadDesignerPosts(String designerId);

  /// Likes or unlikes a post; throws when the server refuses.
  Future<void> setLiked(String postId, {required bool liked});

  /// Saves or unsaves a post; throws when the server refuses.
  Future<void> setSaved(String postId, {required bool saved});

  /// Flags a post for the moderation team.
  Future<void> reportPost(String postId, String reason);
}
