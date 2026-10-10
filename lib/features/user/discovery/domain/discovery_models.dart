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

/// Designer tile on the search screen ("Featured Designers").
class FeaturedDesigner {
  const FeaturedDesigner({
    required this.id,
    required this.name,
    required this.category,
    required this.imageUrl,
  });

  final String id;
  final String name;

  /// Short label under the name, e.g. "Designer" or "Boutique".
  final String category;

  /// Picture URL from the backend (mock data may use a bundled asset path).
  final String? imageUrl;
}

/// Everything the search screen shows before the user types.
class SearchSuggestions {
  const SearchSuggestions({
    required this.popularSearches,
    required this.featuredDesigners,
  });

  final List<String> popularSearches;
  final List<FeaturedDesigner> featuredDesigners;

  bool get isEmpty => popularSearches.isEmpty && featuredDesigners.isEmpty;
}

/// Order of the search results ("Nearby" / "Rating" chips).
enum DesignerSort { nearby, rating }
