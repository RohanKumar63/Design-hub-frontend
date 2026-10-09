import 'feed_models.dart';

/// Source of the user's feed. The mock is swapped for the real API later
/// without touching the screen.
abstract interface class FeedRepository {
  Future<FeedPage> loadFeed(FeedFilter filter);
}
