import 'feed_models.dart';

/// Source of the user's feed. The mock is swapped for the real API later
/// without touching the screens.
abstract interface class FeedRepository {
  /// Posts for [filter] plus the designers the user follows.
  Future<FeedPage> loadFeed(FeedFilter filter);

  /// Likes or unlikes a post; throws when the server refuses.
  Future<void> setLiked(String postId, {required bool liked});

  /// Saves or unsaves a post; throws when the server refuses.
  Future<void> setSaved(String postId, {required bool saved});
}
