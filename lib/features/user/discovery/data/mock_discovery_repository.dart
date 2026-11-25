import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../domain/discovery_models.dart';
import '../domain/discovery_repository.dart';
import '../../../../core/mock/mock_media.dart';

/// Home and search data built from [MockBackend], so every card carries a
/// real designer id that opens that designer's own store. Toggle
/// [simulateError] / [simulateEmpty] to see the error and empty states.
class MockDiscoveryRepository implements DiscoveryRepository {
  /// Sample home slides (mock builds only). Against the server Home shows
  /// only the slides made in the admin panel (`GET /api/home` →
  /// `heroSlides`), never these.
  static const sampleSlides = [
    HeroSlide(
      id: 'bridal',
      eyebrow: 'BRIDAL COLLECTION ——',
      title: 'Design\nyour Dream Look',
      subtitle:
          'Discover verified designers\nnear you for every special moment.',
      imageUrl: MockMedia.bridal01,
    ),
    HeroSlide(
      id: 'festive',
      eyebrow: 'FESTIVE EDIT ——',
      title: 'Celebrate in\nTimeless Grace',
      subtitle: 'Handcrafted sarees and lehengas\nfor all your celebrations.',
      imageUrl: MockMedia.collectionFestive,
    ),
    HeroSlide(
      id: 'bespoke',
      eyebrow: 'BESPOKE ATELIER ——',
      title: 'Crafted for\nYour Silhouette',
      subtitle: 'Connect with top couturiers\nand bring your vision to life.',
      imageUrl: MockMedia.serviceBridalStudio,
    ),
    HeroSlide(
      id: 'heritage',
      eyebrow: 'HERITAGE WEAVES ——',
      title: 'Royal Craft &\nHeirloom Sarees',
      subtitle: 'Discover authentic silks and\nartisanal weaves for life.',
      imageUrl: MockMedia.collectionSaree,
    ),
  ];

  const MockDiscoveryRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  static const _popularSearches = [
    'Bridal',
    'Saree',
    'Lehenga',
    'Gown',
    'Blouse',
    'Indo Western',
  ];

  /// What customers search for (the server learns these from real searches).
  static const _searchTerms = [
    'Lehenga',
    'Bridal Lehenga',
    'Red Lehenga',
    'Designer Lehenga',
    'Lehenga for Wedding',
    'Lehenga Stores near me',
    'Saree',
    'Silk Saree',
    'Bridal Saree',
    'Designer Saree',
    'Saree for Wedding',
    'Bridal Wear',
    'Bridal Gown',
    'Bridal Blouse',
    'Gown',
    'Party Wear Gown',
    'Evening Gown',
    'Blouse',
    'Designer Blouse',
    'Indo Western',
    'Indo Western Dress',
    'Festive Wear',
    'Party Wear',
    'Custom Design',
    'Couture',
  ];

  static const _maxSuggestions = 6;

  static const _filterOptions = SearchFilterOptions(
    distancesKm: [5, 10, 15, 20, 25, 30],
    categories: [
      FilterCategory(id: 'bridal', label: 'Bridal Wear', iconKey: 'bridal'),
      FilterCategory(id: 'saree', label: 'Sarees', iconKey: 'saree'),
      FilterCategory(id: 'lehenga', label: 'Lehengas', iconKey: 'lehenga'),
      FilterCategory(id: 'blouse', label: 'Blouses', iconKey: 'blouse'),
      FilterCategory(id: 'gown', label: 'Gowns', iconKey: 'gown'),
      FilterCategory(
        id: 'indo-western',
        label: 'Indo-Western',
        iconKey: 'indo-western',
      ),
      FilterCategory(id: 'festive', label: 'Festive Wear', iconKey: 'festive'),
      FilterCategory(id: 'custom', label: 'Custom Design', iconKey: 'custom'),
    ],
    budgetMin: 2000,
    budgetMax: 100000,
    budgetStep: 1000,
    budgetMarks: [2000, 25000, 50000, 75000, 100000],
  );

  /// Words that put a designer in a filter category (the server would
  /// store the category on each designer instead).
  static const _categoryWords = <String, List<String>>{
    'bridal': ['bridal'],
    'saree': ['saree'],
    'lehenga': ['lehenga'],
    'blouse': ['blouse'],
    'gown': ['gown'],
    'indo-western': ['indo western', 'fusion'],
    'festive': ['festive'],
    'custom': ['custom'],
  };

  /// Everything searchable about a designer, lower case.
  static String _searchText(MockDesigner d) => [
    d.name,
    ...d.tags,
    ...d.categories,
    for (final s in d.services) s.title,
  ].join(' ').toLowerCase().replaceAll('-', ' ');

  static bool _passes(MockDesigner d, DesignerFilters f) {
    if (f.maxDistanceKm != null &&
        MockBackend.distanceKm(d) > f.maxDistanceKm!) {
      return false;
    }
    if (f.categoryIds.isNotEmpty) {
      final text = _searchText(d);
      final inAny = f.categoryIds.any(
        (id) => (_categoryWords[id] ?? [id]).any(text.contains),
      );
      if (!inAny) return false;
    }
    if (f.hasBudget) {
      final inBudget = d.services.any(
        (s) =>
            s.status == 'active' &&
            // The service's range overlaps the budget.
            (s.priceMax ?? s.price) >= (f.minBudget ?? 0) &&
            s.price <= (f.maxBudget ?? double.infinity),
      );
      if (!inBudget) return false;
    }
    if (f.availableOnly) {
      // Accepting bookings on My Availability; designers who never set it
      // up are bookable on the days their store is open.
      final accepting =
          MockBackend.schedules[d.id]?.accepting ?? d.opensHour != null;
      if (!accepting) return false;
    }
    return true;
  }

  @override
  Future<List<StyleCategory>> loadStyleCategories({
    required String city,
  }) async {
    await _guard(300);
    if (simulateEmpty) return const [];
    // Counted like a search for the style's tag (singular form too, so
    // "Sarees" also finds "saree").
    final near = MockBackend.nearby(limit: 1000);
    int count(StyleCategory c) {
      final word = (c.tag.isNotEmpty ? c.tag : c.name).toLowerCase();
      final stem = word.endsWith('s')
          ? word.substring(0, word.length - 1)
          : word;
      return near.where((d) => _searchText(d).contains(stem)).length;
    }

    return [
      for (final c in MockBackend.styleCategories)
        StyleCategory(
          id: c.id,
          name: c.name,
          imageUrl: c.imageUrl,
          tag: c.tag,
          designerCount: count(c),
        ),
    ];
  }

  @override
  Future<SearchFilterOptions> loadFilterOptions() async {
    await _guard(150);
    return _filterOptions;
  }

  /// Card data for [d] (also used by the wishlist mock).
  static DesignerSummary summaryOf(MockDesigner d) => _summary(d);

  static DesignerSummary _summary(MockDesigner d) => DesignerSummary(
    id: d.id,
    name: d.name,
    city: d.area,
    rating: d.rating,
    reviewCount: d.reviewCount,
    distanceKm: MockBackend.distanceKm(d),
    tags: d.tags,
    imageUrl: d.coverUrl,
    isPromoted: d.isPromoted,
    latitude: d.latitude,
    longitude: d.longitude,
    followerCount: d.followerCount,
    category: d.categories.take(2).join(' · '),
    description: d.bio,
    logoUrl: d.avatarUrl,
    isVerified: d.isVerified,
  );

  Future<void> _guard([int ms = 500]) async {
    await fakeDelay(ms);
    if (simulateError) throw Exception('Mock error');
  }

  @override
  Future<HomeFeed> loadHomeFeed({required String city}) async {
    await _guard();
    if (simulateEmpty) {
      return const HomeFeed(reels: [], topDesigners: [], nearbyDesigners: []);
    }
    // Featured reels matching the curated home design, followed by top designer reels.
    final aarohi = MockBackend.designer('aarohi-couture');
    final featuredReels = (aarohi != null && aarohi.reels.length >= 4)
        ? [
            for (final r in aarohi.reels.take(4))
              ReelPreview(
                id: r.id,
                title: r.title,
                designerId: aarohi.id,
                designerName: aarohi.name,
                thumbnailUrl: r.thumbnailUrl,
                views: r.views,
              ),
          ]
        : <ReelPreview>[];
    final otherReels = [
      for (final d in MockBackend.designers)
        if (d.id != 'aarohi-couture' && d.reels.isNotEmpty)
          () {
            final r = d.reels.reduce((a, b) => a.views >= b.views ? a : b);
            return ReelPreview(
              id: r.id,
              title: r.title,
              designerId: d.id,
              designerName: d.name,
              thumbnailUrl: r.thumbnailUrl,
              views: r.views,
            );
          }(),
    ];
    final reels = [...featuredReels, ...otherReels].take(8).toList();
    return HomeFeed(
      reels: reels,
      topDesigners: MockBackend.byIds(MockBackend.topIds)
          .map(_summary)
          .toList(),
      // Follows the customer's place, which the server knows from the
      // session (the mock reads it from `Session`).
      nearbyDesigners: MockBackend.nearby().map(_summary).toList(),
      styleCategories: List.unmodifiable(MockBackend.styleCategories),
      heroSlides: sampleSlides,
      stores:
          (MockBackend.nearby(limit: 20)
                ..sort((a, b) => b.rating.compareTo(a.rating)))
              .take(6)
              .map(_summary)
              .toList(),
    );
  }

  @override
  Future<List<String>> loadSearchSuggestions({
    required String query,
    required String city,
  }) async {
    await _guard(200);
    if (simulateEmpty) return const [];
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _popularSearches;
    // Search terms, then store names; an exact match goes first.
    final terms = [
      ..._searchTerms,
      for (final d in MockBackend.designers) d.name,
    ].where((t) => t.toLowerCase().contains(q)).toList();
    final ranked = [
      ...terms.where((t) => t.toLowerCase() == q),
      ...terms.where((t) => t.toLowerCase() != q),
    ];
    return ranked.take(_maxSuggestions).toList();
  }

  @override
  Future<List<DesignerSummary>> loadNearby({
    required String city,
    required int radiusKm,
  }) => searchDesigners(
    query: '',
    city: city,
    filters: DesignerFilters(maxDistanceKm: radiusKm),
  );

  @override
  Future<List<DesignerSummary>> searchDesigners({
    required String query,
    required String city,
    DesignerSort sort = DesignerSort.nearby,
    DesignerFilters filters = const DesignerFilters(),
  }) async {
    await _guard(300);
    if (simulateEmpty) return const [];
    final q = query.trim().toLowerCase();
    // Every word typed must be found somewhere on the designer, so
    // "Bridal Lehenga" finds designers tagged with both. Words that only
    // steer the search ("for", "near", "stores") are skipped.
    const filler = {
      'a',
      'and',
      'for',
      'in',
      'me',
      'near',
      'of',
      'store',
      'stores',
      'the',
      'designer',
      'designers',
    };
    final words = q
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && !filler.contains(w))
        .toList();
    bool matches(MockDesigner d) => words.every(_searchText(d).contains);

    // Nothing typed (or only filler words): every designer.
    final hits = words.isEmpty
        ? MockBackend.designers
        : MockBackend.designers.where(matches);
    final results = hits
        .where((d) => _passes(d, filters))
        .map(_summary)
        .toList();
    switch (sort) {
      case DesignerSort.nearby:
        results.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      case DesignerSort.rating:
        results.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return results;
  }
}
