/// Short vertical-video preview shown on the home screen.
class ReelPreview {
  const ReelPreview({
    required this.id,
    required this.title,
    required this.designerId,
    required this.designerName,
    required this.thumbnailUrl,
    required this.views,
  });

  final String id;
  final String title;

  /// Owner of the reel; tapping the reel opens this designer's store.
  final String designerId;
  final String designerName;

  /// Picture URL from the backend (mock data may use a bundled asset path).
  final String? thumbnailUrl;

  /// Raw play count; format with `Formatters.compactCount`.
  final int views;
}

/// Designer summary used by the home cards.
class DesignerSummary {
  const DesignerSummary({
    required this.id,
    required this.name,
    required this.city,
    required this.rating,
    required this.reviewCount,
    required this.distanceKm,
    required this.tags,
    required this.imageUrl,
    this.isPromoted = false,
  });

  final String id;
  final String name;
  final String city;
  final double rating;
  final int reviewCount;
  final double distanceKm;
  final List<String> tags;

  /// Picture URL from the backend (mock data may use a bundled asset path).
  final String? imageUrl;

  /// Must always render a "Sponsored" label when true (PRD §10).
  final bool isPromoted;
}

/// Everything the user home screen renders.
class HomeFeed {
  const HomeFeed({
    required this.reels,
    required this.topDesigners,
    required this.nearbyDesigners,
  });

  final List<ReelPreview> reels;
  final List<DesignerSummary> topDesigners;
  final List<DesignerSummary> nearbyDesigners;

  bool get isEmpty =>
      reels.isEmpty && topDesigners.isEmpty && nearbyDesigners.isEmpty;
}

/// A fashion category the customer can filter by.
class FilterCategory {
  const FilterCategory({
    required this.id,
    required this.label,
    required this.iconKey,
  });

  /// Sent back to the backend in [DesignerFilters.categoryIds].
  final String id;
  final String label;

  /// Picks the icon on the device (`filterCategoryIcon`).
  final String iconKey;
}

/// What the Filters sheet offers; decided by the backend.
class SearchFilterOptions {
  const SearchFilterOptions({
    required this.distancesKm,
    required this.categories,
    required this.budgetMin,
    required this.budgetMax,
    required this.budgetStep,
    required this.budgetMarks,
  });

  final List<int> distancesKm;
  final List<FilterCategory> categories;

  /// Ends of the price slider, in rupees.
  final int budgetMin;
  final int budgetMax;
  final int budgetStep;

  /// Prices labelled under the slider.
  final List<int> budgetMarks;
}

/// The customer's choices on the Filters sheet. Everything is optional;
/// `const DesignerFilters()` = no filtering.
class DesignerFilters {
  const DesignerFilters({
    this.maxDistanceKm,
    this.categoryIds = const {},
    this.minBudget,
    this.maxBudget,
    this.availableOnly = false,
  });

  /// Only designers within this distance of the customer.
  final int? maxDistanceKm;

  /// Designers in any of these categories.
  final Set<String> categoryIds;

  /// Designers with a service priced in this range (rupees); `null` = no
  /// limit on that side.
  final int? minBudget;
  final int? maxBudget;

  /// Only designers currently accepting appointments.
  final bool availableOnly;

  bool get hasBudget => minBudget != null || maxBudget != null;

  /// How many kinds of filter are on (the badge on the Filters button).
  int get count =>
      (maxDistanceKm != null ? 1 : 0) +
      (categoryIds.isNotEmpty ? 1 : 0) +
      (hasBudget ? 1 : 0) +
      (availableOnly ? 1 : 0);

  bool get isEmpty => count == 0;
}

/// A search handed to the results page ("See all").
class SearchRequest {
  const SearchRequest({
    required this.query,
    this.filters = const DesignerFilters(),
  });

  final String query;
  final DesignerFilters filters;
}

/// Order of the search results ("Nearby" / "Rating" chips).
enum DesignerSort { nearby, rating }
