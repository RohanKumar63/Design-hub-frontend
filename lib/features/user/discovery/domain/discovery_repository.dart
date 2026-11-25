import 'discovery_models.dart';

/// Source of the home feed. Screens only depend on this interface; swap the
/// mock for a real implementation later without touching the UI.
abstract interface class DiscoveryRepository {
  Future<HomeFeed> loadHomeFeed({required String city});

  /// Search terms to offer for what has been typed so far; with an empty
  /// [query] these are the popular searches.
  Future<List<String>> loadSearchSuggestions({
    required String query,
    required String city,
  });

  /// Every "Explore by Style" category, each with how many designers near
  /// the customer offer it (Home → Explore by Style → See all).
  Future<List<StyleCategory>> loadStyleCategories({required String city});

  /// Live stores within [radiusKm] of the customer (their GPS position,
  /// else the centre of [city]), nearest first. Home → Designers Near You
  /// with its 5 / 10 / 15 km chips.
  Future<List<DesignerSummary>> loadNearby({
    required String city,
    required int radiusKm,
  });

  /// Distances, categories and the price range of the Filters sheet.
  Future<SearchFilterOptions> loadFilterOptions();

  /// Designers matching [query] and [filters], ordered by [sort]. An empty
  /// [query] gives the designers to show before anything is typed.
  Future<List<DesignerSummary>> searchDesigners({
    required String query,
    required String city,
    DesignerSort sort = DesignerSort.nearby,
    DesignerFilters filters = const DesignerFilters(),
  });
}
