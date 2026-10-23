import '../../discovery/domain/discovery_models.dart';

/// The signed-in customer's saved designers (the hearts). The mock is
/// swapped for the real API without touching the screens.
abstract interface class WishlistRepository {
  /// Ids of saved designers (for the hearts everywhere).
  Future<Set<String>> loadSavedIds();

  /// The saved designers as cards, most recently saved first (Wishlist
  /// page).
  Future<List<DesignerSummary>> loadWishlist();

  /// Saves or removes; throws when the server refuses.
  Future<void> setSaved(String designerId, {required bool saved});
}
