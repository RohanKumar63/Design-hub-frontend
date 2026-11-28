import '../../feed/domain/feed_models.dart';

/// Server result after following or unfollowing a store.
class FollowResult {
  const FollowResult({required this.followedByMe, this.followerCount});

  final bool followedByMe;
  final int? followerCount;
}

/// Which designers the signed-in user follows. The mock is swapped for the
/// real API without touching the screens.
abstract interface class FollowRepository {
  /// Ids of followed designers.
  Future<Set<String>> loadFollowing();

  /// The followed stores with name, photo and category (Profile →
  /// Following, the Following page, the Feed's "Designers You Follow").
  Future<List<FollowedDesigner>> loadFollowedStores();

  /// Follows or unfollows; throws when the server refuses.
  Future<FollowResult?> setFollowing(String designerId, {required bool follow});
}
