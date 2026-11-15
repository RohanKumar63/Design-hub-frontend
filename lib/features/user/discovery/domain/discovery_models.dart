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
    this.latitude,
    this.longitude,
    this.followerCount = 0,
    this.category = '',
    this.description = '',
    this.logoUrl,
    this.distanceText = '',
    this.isVerified = false,
  });

  /// Verified by the admin: only then the card shows the Verified badge.
  final bool isVerified;

  /// The server's own wording of [distanceKm] ("800 m away", "At
  /// location"); `''` = the app formats [distanceKm].
  final String distanceText;

  final int followerCount;

  /// What the store makes, e.g. "Bridal Wear · Custom Design" (Stores list).
  final String category;

  /// Short pitch shown on the Stores list.
  final String description;

  /// Store logo / owner photo shown over the store picture.
  final String? logoUrl;

  /// Studio pin for the map view / directions; `null` = use the name + city.
  final double? latitude;
  final double? longitude;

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
/// One slide of the customer home slider ("Design your Dream Look").
/// Admin content: the backend decides the text, picture, order and where
/// the button goes.
class HeroSlide {
  const HeroSlide({
    required this.id,
    required this.title,
    required this.imageUrl,
    this.eyebrow = '',
    this.subtitle = '',
    this.buttonLabel = 'Explore Designers',
    this.styleId,
  });

  final String id;

  /// Small line above the title, e.g. "BRIDAL COLLECTION ——".
  final String eyebrow;

  /// May contain a line break, e.g. "Celebrate in\nTimeless Grace".
  final String title;
  final String subtitle;
  final String buttonLabel;
  final String imageUrl;

  /// The button opens this "Explore by Style" category ([StyleCategory.id]);
  /// `null` or unknown opens search.
  final String? styleId;

  factory HeroSlide.fromJson(Map<String, dynamic> json) => HeroSlide(
    id: '${json['id'] ?? ''}',
    eyebrow: json['eyebrow'] as String? ?? '',
    title: json['title'] as String? ?? '',
    subtitle: json['subtitle'] as String? ?? '',
    buttonLabel: json['buttonLabel'] as String? ?? 'Explore Designers',
    imageUrl: json['imageUrl'] as String? ?? '',
    styleId: json['styleId'] as String?,
  );
}

class HomeFeed {
  const HomeFeed({
    required this.reels,
    required this.topDesigners,
    required this.nearbyDesigners,
    this.styleCategories = const [],
    this.stores = const [],
    this.heroSlides = const [],
  });

  final List<ReelPreview> reels;
  final List<DesignerSummary> topDesigners;
  final List<DesignerSummary> nearbyDesigners;

  /// Categories under "Explore by Style", editable by admins via backend CMS.
  final List<StyleCategory> styleCategories;

  /// "Stores" list at the bottom of home: best-rated stores in the city.
  final List<DesignerSummary> stores;

  /// Home slider at the top, in order; empty hides it. Admin content.
  final List<HeroSlide> heroSlides;

  bool get isEmpty =>
      reels.isEmpty && topDesigners.isEmpty && nearbyDesigners.isEmpty;
}

/// A fashion style category under "Explore by Style" on the home screen.
/// In production, categories and their dress cover photos are editable by administrators
/// in the admin panel and delivered dynamically over the discovery API.
class StyleCategory {
  const StyleCategory({
    required this.id,
    required this.name,
    required this.imageUrl,
    this.tag = '',
    this.designerCount,
  });

  final String id;
  final String name;

  /// Designers offering this style near the customer ("All Styles" page);
  /// `null` when the backend did not count them.
  final int? designerCount;

  /// Garment / dress picture URL from the backend / CDN (admin-configurable).
  final String imageUrl;

  /// Search tag associated with this style (e.g. 'Bridal', 'Sarees').
  final String tag;

  factory StyleCategory.fromJson(Map<String, dynamic> json) => StyleCategory(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    imageUrl: json['imageUrl'] as String? ?? json['image_url'] as String? ?? '',
    tag: json['tag'] as String? ?? '',
    designerCount: (json['designerCount'] as num?)?.toInt(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'imageUrl': imageUrl,
    'tag': tag,
    'designerCount': ?designerCount,
  };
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
