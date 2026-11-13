import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/session/session.dart';
import '../domain/discovery_models.dart';
import '../domain/discovery_repository.dart';
import 'mock_discovery_repository.dart';

/// Customer discovery from the server (admin routes in the panel's
/// "Routes the Flutter app reads"):
/// - `GET /api/home?city=&lat=&lng=`: `heroSlides` (Admin → Content → Home slider,
///   active only, in order; slides without an `imageUrl` are skipped),
///   `styleCategories`, `topDesigners`, `nearbyDesigners`, `stores`.
/// - **"Explore by Style" = Admin → Categories → Explore by Style tab**,
///   sent as `styleCategories` (`{ id, name, imageUrl, tag,
///   designerCount }`). It is a different list from "Designer categories"
///   (what designers pick in store setup, `GET /api/categories`), which
///   must never show here. No styles (or no `/api/home` yet) hides the row.
/// - `GET /api/search/filters`: the Filters sheet's categories
///   (`{ id, label, iconKey }`, Admin → Categories → Search filters).
///
/// - `GET /api/home-slides`: the home slider when `/api/home` has none.
///
/// While `/api/home` does not exist (404) Home has no designers (never
/// sample ones). Search
/// (`/api/designers`, `/api/search/suggestions`) uses [fallback] while
/// those routes answer 404.
class ApiDiscoveryRepository implements DiscoveryRepository {
  ApiDiscoveryRepository(
    this._api, {
    this.fallback = const MockDiscoveryRepository(simulateEmpty: true),
  });

  final ApiClient _api;
  final DiscoveryRepository fallback;

  @override
  Future<HomeFeed> loadHomeFeed({required String city}) async {
    final feed = homeFeedFromJson(await _home(city) ?? ApiMap(const {}));
    if (feed.heroSlides.isNotEmpty) return feed;
    // The admin home slider has its own route.
    return HomeFeed(
      reels: feed.reels,
      topDesigners: feed.topDesigners,
      nearbyDesigners: feed.nearbyDesigners,
      styleCategories: feed.styleCategories,
      stores: feed.stores,
      heroSlides: await _homeSlides(),
    );
  }

  /// Admin → Content → Home slider: `GET /api/home-slides` →
  /// `{ slides: [{ id, eyebrow, title, subtitle, buttonLabel, buttonOpens,
  /// categoryId, imageUrl, isActive, showSlide, position }] }`. Only shown
  /// slides, in `position` order. Never fails Home: no slider instead.
  Future<List<HeroSlide>> _homeSlides() async {
    try {
      return homeSlidesFromJson(await _api.get('/api/home-slides'));
    } catch (_) {
      return const [];
    }
  }

  /// Reads the `/api/home-slides` answer (public for tests).
  static List<HeroSlide> homeSlidesFromJson(Object? json) {
    final list = switch (json) {
      final List<dynamic> l => [
        for (final s in l)
          if (s is Map<String, dynamic>) ApiMap(s),
      ],
      final Map<String, dynamic> m => ApiMap(
        m,
      ).unwrap('data').list(['slides', 'homeSlides', 'items']),
      _ => const <ApiMap>[],
    };
    final shown = [
      for (final s in list)
        if (s.any(['isActive']) != false && s.any(['showSlide']) != false) s,
    ]..sort((a, b) => a.number(['position']).compareTo(b.number(['position'])));
    return [for (final s in shown) ?_slide(s)];
  }

  /// Home → Explore by Style → See all: the same admin style list.
  @override
  Future<List<StyleCategory>> loadStyleCategories({
    required String city,
  }) async => (await loadHomeFeed(city: city)).styleCategories;

  /// The `/api/home` answer, or `null` while the route does not exist.
  /// Other errors are thrown (Home shows its error state).
  Future<ApiMap?> _home(String city) async {
    try {
      final json = await _api.get(
        '/api/home',
        query: {if (city.isNotEmpty) 'city': city, ..._position()},
      );
      return json is Map<String, dynamic>
          ? ApiMap(json).unwrap('data')
          : ApiMap(const {});
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  /// Reads the `/api/home` answer (public for tests).
  static HomeFeed homeFeedFromJson(ApiMap m) => HomeFeed(
    reels: const [],
    heroSlides: [
      for (final s in m.list(['heroSlides', 'slides', 'banners'])) ?_slide(s),
    ],
    styleCategories: [
      for (final c in m.list(['styleCategories', 'styles'])) ?_style(c),
    ],
    topDesigners: m.list(['topDesigners']).map(_designer).toList(),
    nearbyDesigners: m
        .list(['nearbyDesigners', 'nearby'])
        .map(_designer)
        .toList(),
    stores: m.list(['stores']).map(_designer).toList(),
  );

  static HeroSlide? _slide(ApiMap s) {
    final image = s.strOrNull(['imageUrl', 'image', 'url']);
    if (image == null) return null;
    return HeroSlide(
      id: s.str(['id', '_id'], image),
      eyebrow: s.str(['eyebrow']),
      title: s.str(['title']),
      subtitle: s.str(['subtitle']),
      buttonLabel: s.str(['buttonLabel'], 'Explore Designers'),
      imageUrl: image,
      // The button opens this style; "Search (no style)" opens search.
      styleId: s.str(['buttonOpens']).toLowerCase().contains('no style')
          ? null
          : s.strOrNull(['styleId', 'categoryId']),
    );
  }

  static StyleCategory? _style(ApiMap c) {
    final name = c.str(['name', 'title', 'label']).trim();
    if (name.isEmpty) return null;
    return StyleCategory(
      id: c.str(['id', '_id'], name),
      name: name,
      imageUrl: c.str(['imageUrl', 'image', 'iconUrl', 'coverUrl']),
      tag: c.str(['tag'], name),
      designerCount: c.any(['designerCount']) == null
          ? null
          : c.number(['designerCount']).toInt(),
    );
  }

  static DesignerSummary _designer(ApiMap d) => DesignerSummary(
    id: d.str(['id', 'designerId', '_id']),
    name: d.str(['name', 'businessName', 'storeName', 'displayName']),
    city: d.str(['city', 'area', 'location']),
    rating: d.number(['rating', 'averageRating']).toDouble(),
    reviewCount: d.number(['reviewCount']).toInt(),
    distanceKm: d.number(['distanceKm', 'distance']).toDouble(),
    tags: [
      for (final t in (d.any(['tags']) as List?) ?? const [])
        if (t is String) t,
    ],
    imageUrl: d.strOrNull(['coverUrl', 'bannerUrl', 'imageUrl']),
    isPromoted: d.any(['isPromoted']) == true,
    latitude: d.any(['latitude']) == null
        ? null
        : d.number(['latitude']).toDouble(),
    longitude: d.any(['longitude']) == null
        ? null
        : d.number(['longitude']).toDouble(),
    followerCount: d.number(['followerCount']).toInt(),
    category: d.str(['category']),
    description: d.str(['description', 'bio', 'tagline']),
    logoUrl: d.strOrNull(['logoUrl', 'profilePhotoUrl', 'avatarUrl']),
  );

  /// `lat` / `lng` when the customer is on live location, so the server
  /// measures `distanceKm` from the phone. Without them (a chosen city) the
  /// server measures from the centre of `city`.
  static Map<String, String> _position() {
    final u = Session.user;
    if (u?.latitude == null || u?.longitude == null) return const {};
    return {
      'lat': u!.latitude!.toStringAsFixed(6),
      'lng': u.longitude!.toStringAsFixed(6),
    };
  }

  /// `GET /api/search/suggestions?q=&city=` → `["Bridal Lehenga", …]` or
  /// `{ suggestions: […] }`. No route (404) → the app's own suggestions.
  @override
  Future<List<String>> loadSearchSuggestions({
    required String query,
    required String city,
  }) async {
    try {
      final json = await _api.get(
        '/api/search/suggestions',
        query: {'q': query.trim(), if (city.isNotEmpty) 'city': city},
      );
      final raw = switch (json) {
        final List<dynamic> l => l,
        {'suggestions': final List<dynamic> l} => l,
        {'data': final List<dynamic> l} => l,
        _ => const <dynamic>[],
      };
      return [
        for (final s in raw)
          if (s is String && s.trim().isNotEmpty) s.trim(),
      ];
    } on ApiException catch (e) {
      if (e.status != 404) rethrow;
      return fallback.loadSearchSuggestions(query: query, city: city);
    }
  }

  /// `GET /api/search/filters` → `{ categories: [{ id, label, iconKey }] }`
  /// (Admin → Categories → Search filters). Distances and the price range
  /// are app settings, not admin content. No route (404), an unreadable
  /// answer or no categories → no categories (the Filters sheet hides that
  /// section); never a sample list.
  @override
  Future<SearchFilterOptions> loadFilterOptions() async {
    final local = await fallback.loadFilterOptions();
    var categories = const <FilterCategory>[];
    try {
      final json = await _api.get('/api/search/filters', auth: false);
      if (json is Map<String, dynamic>) {
        categories = filterCategoriesFromJson(ApiMap(json).unwrap('data'));
      }
    } catch (_) {
      // Not on the server yet: no categories.
    }
    return SearchFilterOptions(
      distancesKm: local.distancesKm,
      categories: categories,
      budgetMin: local.budgetMin,
      budgetMax: local.budgetMax,
      budgetStep: local.budgetStep,
      budgetMarks: local.budgetMarks,
    );
  }

  /// Filter categories (public for tests); unknown `iconKey` = `other`.
  static List<FilterCategory> filterCategoriesFromJson(ApiMap m) => [
    for (final c in m.list(['categories', 'filters']))
      if (c.str(['label', 'name']).trim() case final label
          when label.isNotEmpty)
        FilterCategory(
          id: c.str(['id', '_id'], label),
          label: label,
          iconKey: c.str(['iconKey'], 'other'),
        ),
  ];

  /// `GET /api/designers?q=&city=&lat=&lng=&sort=nearby|rating
  /// &maxDistanceKm=&categories=a,b&minBudget=&maxBudget=&availableOnly=true`
  /// → `[designer]` or `{ designers: […] }`, each with `distanceKm` from
  /// the customer (same fields as Home's designers). The server filters
  /// and sorts. No route (404) → [fallback].
  @override
  Future<List<DesignerSummary>> searchDesigners({
    required String query,
    required String city,
    DesignerSort sort = DesignerSort.nearby,
    DesignerFilters filters = const DesignerFilters(),
  }) async {
    try {
      final json = await _api.get(
        '/api/designers',
        query: {
          if (query.trim().isNotEmpty) 'q': query.trim(),
          if (city.isNotEmpty) 'city': city,
          ..._position(),
          'sort': sort.name,
          if (filters.maxDistanceKm case final km?) 'maxDistanceKm': '$km',
          if (filters.categoryIds.isNotEmpty)
            'categories': filters.categoryIds.join(','),
          if (filters.minBudget case final min?) 'minBudget': '$min',
          if (filters.maxBudget case final max?) 'maxBudget': '$max',
          if (filters.availableOnly) 'availableOnly': 'true',
        },
      );
      final list = switch (json) {
        final List<dynamic> l || {'data': final List<dynamic> l} => [
          for (final d in l)
            if (d is Map<String, dynamic>) ApiMap(d),
        ],
        final Map<String, dynamic> m => ApiMap(
          m,
        ).unwrap('data').list(['designers', 'results', 'items']),
        _ => const <ApiMap>[],
      };
      return list.map(_designer).toList();
    } on ApiException catch (e) {
      if (e.status != 404) rethrow;
      return fallback.searchDesigners(
        query: query,
        city: city,
        sort: sort,
        filters: filters,
      );
    }
  }
}
