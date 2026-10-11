import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../domain/discovery_models.dart';
import '../domain/discovery_repository.dart';

/// Home and search data built from [MockBackend], so every card carries a
/// real designer id that opens that designer's own store. Toggle
/// [simulateError] / [simulateEmpty] to see the error and empty states.
class MockDiscoveryRepository implements DiscoveryRepository {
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
  );

  Future<void> _guard() async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
  }

  @override
  Future<HomeFeed> loadHomeFeed({required String city}) async {
    await _guard();
    if (simulateEmpty) {
      return const HomeFeed(reels: [], topDesigners: [], nearbyDesigners: []);
    }
    // The most-viewed reel of each designer, newest designers first.
    final reels = [
      for (final d in MockBackend.designers)
        if (d.reels.isNotEmpty)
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
    ].take(6).toList();
    return HomeFeed(
      reels: reels,
      topDesigners: MockBackend.byIds(MockBackend.topIds)
          .map(_summary)
          .toList(),
      // Follows the customer's place, which the server knows from the
      // session (the mock reads it from `Session`).
      nearbyDesigners: MockBackend.nearby().map(_summary).toList(),
    );
  }

  @override
  Future<SearchSuggestions> loadSearchSuggestions({
    required String city,
  }) async {
    await _guard();
    if (simulateEmpty) {
      return const SearchSuggestions(
        popularSearches: [],
        featuredDesigners: [],
      );
    }
    return SearchSuggestions(
      popularSearches: _popularSearches,
      featuredDesigners: [
        for (final d in MockBackend.byIds(MockBackend.featuredIds))
          FeaturedDesigner(
            id: d.id,
            name: d.name,
            category: 'Designer',
            imageUrl: d.coverUrl,
          ),
      ],
    );
  }

  @override
  Future<List<DesignerSummary>> searchDesigners({
    required String query,
    required String city,
    DesignerSort sort = DesignerSort.nearby,
  }) async {
    await _guard();
    if (simulateEmpty) return const [];
    final q = query.trim().toLowerCase();
    bool matches(MockDesigner d) =>
        d.name.toLowerCase().contains(q) ||
        d.tags.any((t) => t.toLowerCase().contains(q)) ||
        d.categories.any((c) => c.toLowerCase().contains(q));
    // Real matches first; when nothing matches, fall back to the default
    // results so every popular search shows something in the mock.
    final hits = q.isEmpty
        ? <MockDesigner>[]
        : MockBackend.designers.where(matches).toList();
    final results =
        (hits.isEmpty ? MockBackend.byIds(MockBackend.searchIds) : hits)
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
