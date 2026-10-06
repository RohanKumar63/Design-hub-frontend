import 'discovery_models.dart';

/// Source of the home feed. Screens only depend on this interface; swap the
/// mock for a real implementation later without touching the UI.
abstract interface class DiscoveryRepository {
  Future<HomeFeed> loadHomeFeed({required String city});

  /// Popular searches + featured designers for the search screen.
  Future<SearchSuggestions> loadSearchSuggestions({required String city});

  /// Designers matching [query] in [city], ordered by [sort].
  Future<List<DesignerSummary>> searchDesigners({
    required String query,
    required String city,
    DesignerSort sort = DesignerSort.nearby,
  });
}
