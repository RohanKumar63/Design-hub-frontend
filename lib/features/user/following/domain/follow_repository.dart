/// Which designers the signed-in user follows. The mock is swapped for the
/// real API without touching the screens.
abstract interface class FollowRepository {
  /// Ids of followed designers.
  Future<Set<String>> loadFollowing();

  /// Follows or unfollows; throws when the server refuses.
  Future<void> setFollowing(String designerId, {required bool follow});
}
