import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/session/session.dart';
import '../../../../core/session/user_role.dart';
import '../../../designer/content/domain/content_models.dart';
import '../../../designer/portfolio/domain/designer_portfolio.dart';
import '../../../designer/profile/domain/designer_profile.dart' as own;
import '../../../designer/profile/domain/designer_profile_repository.dart';
import '../../../designer/services/domain/designer_service.dart' as own;
import '../../../designer/store_setup/data/api_designer_store.dart';
import '../domain/designer_profile.dart';
import '../domain/designer_repository.dart';

/// Store pages from the server.
///
/// - **The signed-in designer's own store** (View Store, Store is Live,
///   My Store): built from what the designer manages on the server:
///   `GET /api/designer/store` (name, category, tagline, address),
///   `GET /api/designer/profile` (bio, photo, banner, links), their active
///   collections, portfolio, reels, post count and followers.
/// - **Any other store**: `GET /api/stores/{id}`. The backend README has no
///   public store endpoint yet; until it does, other stores answer "not
///   found" (never sample data).
class ApiDesignerRepository implements DesignerRepository {
  const ApiDesignerRepository({
    required this.store,
    required this.profile,
    required this.services,
    required this.portfolio,
    required this.content,
  });

  final ApiDesignerStore store;
  final DesignerProfileRepository profile;
  final own.DesignerServiceRepository services;
  final DesignerPortfolioRepository portfolio;
  final ContentRepository content;

  ApiClient get _api => store.api;

  /// The signed-in designer's id (the server's user id).
  static String? get ownId {
    final u = Session.user;
    if (u == null || u.role != UserRole.designer) return null;
    return u.designerId ?? u.id;
  }

  static bool isOwn(String id) => id == ownId;

  @override
  Future<DesignerProfile> loadProfile(String id) async {
    if (!isOwn(id)) return _publicStore(id);
    final ApiMap s;
    try {
      s = await store.load();
    } on ApiException catch (e) {
      // 403 / 404 before setup is complete: no store yet.
      if (e.status == 403 || e.status == 404) {
        throw DesignerNotFoundException(id);
      }
      rethrow;
    }
    final info = s.unwrap('basicInfo');
    String text(List<String> keys) =>
        info.str(keys).isNotEmpty ? info.str(keys) : s.str(keys);

    final me = await _or<own.DesignerProfile?>(profile.loadProfile(), null);
    final collections = await _or<List<own.DesignerService>>(
      services.loadServices(),
      const [],
    );
    final categories = await _or<List<PortfolioCategory>>(
      portfolio.loadCategories(),
      const [],
    );
    final reels = await _or<List<ContentSummary>>(
      content.loadMyReels(),
      const [],
    );
    final posts = await _postCount();
    final followers = await _followers(id);

    final name = text(['businessName', 'storeName', 'name']);
    final category = text(['category']);
    final address = text(['studioAddress', 'address']);
    final years = info.number(['yearsOfExperience']).toInt();
    final bio = me?.bio ?? '';
    final active = [
      for (final c in collections)
        if (c.status == own.ServiceStatus.active) c,
    ];
    // One tile per category (its first photo as the cover); tapping it
    // opens all the category's photos.
    final pictures = [
      for (final c in categories)
        if (c.photoUrls.isNotEmpty)
          PortfolioItem(
            id: c.id,
            collectionId: c.id,
            title: c.title,
            imageUrl: c.coverUrl,
            photoCount: c.photoUrls.length,
          ),
    ];
    return DesignerProfile(
      id: id,
      name: name.isNotEmpty ? name : (me?.displayName ?? ''),
      isVerified: me?.isVerified ?? false,
      rating: 0,
      reviewCount: 0,
      distanceKm: 0,
      area: me?.location.isNotEmpty == true ? me!.location : address,
      bio: bio,
      tagline: text(['tagline']),
      bannerUrl: me?.bannerUrl,
      logoUrl: me?.avatarUrl,
      categories: [if (category.isNotEmpty) category],
      opensAt: null,
      closesAt: null,
      address: address,
      latitude: _coord(s, 'latitude'),
      longitude: _coord(s, 'longitude'),
      driveMinutes: 0,
      promoUrl: null,
      services: [for (final c in active) _service(c)],
      portfolio: pictures,
      featuredCollections: pictures.take(4).toList(),
      reels: [
        for (final r in reels)
          DesignerReel(
            id: r.id,
            title: r.title,
            tag: category,
            views: 0,
            thumbnailUrl: r.coverUrl,
            postedAt: r.createdAt,
            isPinned: r.isPinned,
          ),
      ],
      postCount: posts ?? 0,
      followerCount: followers ?? 0,
      owner: me == null
          ? null
          : StoreOwner(
              name: me.fullName,
              role: me.profession,
              about: bio,
              photoUrl: me.avatarUrl,
              experienceYears: years,
              specializations: [if (category.isNotEmpty) category],
              highlights: _strings(
                info.any(['highlights']) ?? s.any(['highlights']),
              ),
            ),
      socialLinks: [
        if (me != null) ...[
          for (final n in own.SocialNetwork.values)
            if (me.socialLinks[n] case final url? when url.isNotEmpty)
              StoreSocialLink(network: _kind(n), url: url),
          if (me.website case final w? when w.isNotEmpty)
            StoreSocialLink(network: SocialNetworkKind.website, url: w),
        ],
      ],
    );
  }

  @override
  Future<List<DesignerService>> loadServices(String designerId) async {
    if (!isOwn(designerId)) {
      return (await _publicStore(designerId)).services;
    }
    final all = await services.loadServices();
    return [
      for (final c in all)
        if (c.status == own.ServiceStatus.active) _service(c),
    ];
  }

  /// The studio pin (`PUT /api/designer/store/location`), read from the
  /// store's `location`, `basicInfo` or top level; `null` when not set.
  static double? _coord(ApiMap store, String key) {
    for (final m in [
      store.unwrap('location'),
      store.unwrap('basicInfo'),
      store,
    ]) {
      if (m.any([key]) != null) return m.number([key]).toDouble();
    }
    return null;
  }

  static DesignerService _service(own.DesignerService c) => DesignerService(
    id: c.id,
    title: c.title,
    price: c.price,
    priceMax: c.priceMax,
    turnaroundDays: c.deliveryDays,
    imageUrl: c.imageUrl,
    description: c.description,
    photoUrls: c.photoUrls,
    badge: c.category.isEmpty ? null : c.category,
  );

  /// `["NIFT Alumna", …]` (or `[{ label }]`) → trimmed, non-empty labels.
  static List<String> _strings(Object? json) => [
    if (json is List)
      for (final e in json)
        if ((e is String
                    ? e
                    : e is Map
                    ? '${e['label'] ?? e['title'] ?? ''}'
                    : '')
                .trim()
            case final t when t.isNotEmpty)
          t,
  ];

  static SocialNetworkKind _kind(own.SocialNetwork n) => switch (n) {
    own.SocialNetwork.youtube => SocialNetworkKind.youtube,
    own.SocialNetwork.facebook => SocialNetworkKind.facebook,
    own.SocialNetwork.pinterest => SocialNetworkKind.pinterest,
    own.SocialNetwork.other => SocialNetworkKind.other,
  };

  /// Another designer's store: `GET /api/stores/{id}` when the server has
  /// it, else "not found".
  Future<DesignerProfile> _publicStore(String id) async {
    try {
      final m = ApiMap(
        await _api.get('/api/stores/$id') as Map<String, dynamic>,
      ).unwrap('store');
      final info = m.unwrap('basicInfo');
      String text(List<String> keys) =>
          info.str(keys).isNotEmpty ? info.str(keys) : m.str(keys);
      final name = text(['businessName', 'storeName', 'name']);
      if (name.isEmpty) throw DesignerNotFoundException(id);
      final category = text(['category']);
      return DesignerProfile(
        id: id,
        name: name,
        isVerified: m.any(['isVerified', 'verified']) == true,
        rating: m.number(['rating']).toDouble(),
        reviewCount: m.number(['reviewCount']).toInt(),
        distanceKm: m.number(['distanceKm', 'distance']).toDouble(),
        area: text(['area', 'city', 'studioAddress']),
        bio: text(['bio', 'about']),
        tagline: text(['tagline']),
        bannerUrl: m.strOrNull(['bannerUrl', 'coverImageUrl']),
        logoUrl: m.strOrNull(['profilePhotoUrl', 'photoUrl', 'logoUrl']),
        categories: [if (category.isNotEmpty) category],
        opensAt: null,
        closesAt: null,
        address: text(['studioAddress', 'address']),
        latitude: _coord(m, 'latitude'),
        longitude: _coord(m, 'longitude'),
        driveMinutes: m.number(['driveMinutes']).toInt(),
        promoUrl: null,
        services: [
          for (final c in m.list(['services', 'collections']))
            DesignerService(
              id: c.str(['id', 'serviceId', 'collectionId']),
              title: c.str(['title']),
              price: num.tryParse(c.str(['price'])) ?? 0,
              turnaroundDays:
                  int.tryParse(
                    RegExp(r'\d+').firstMatch(c.str(['deliveryTime']))?[0] ??
                        '',
                  ) ??
                  0,
              imageUrl: c.list(['images']).firstOrNull?.str(['url']),
              description: c.str(['description']),
              badge: c.strOrNull(['badge', 'category']),
              photoUrls: [
                for (final img in c.list(['images'])) img.str(['url']),
              ],
            ),
        ],
        // One tile per category, as on the designer's own store.
        portfolio: [
          for (final cat in m.list(['portfolio']))
            if (cat.list(['images']).isNotEmpty)
              PortfolioItem(
                id: cat.str(['id', 'category']),
                collectionId: cat.str(['id', 'category']),
                title: cat.str(['category', 'title']),
                imageUrl: cat.list(['images']).first.str(['url']),
                photoCount: cat.list(['images']).length,
              ),
        ],
        reels: const [],
        postCount: m.number(['postsCount', 'postCount']).toInt(),
        followerCount: m.number(['followerCount', 'followersCount']).toInt(),
        // "About the Designer": only from a real `owner` object.
        owner: switch (m.any(['owner']) is Map<String, dynamic>
            ? m.unwrap('owner')
            : null) {
          final o? when o.str(['name', 'fullName']).isNotEmpty => StoreOwner(
            name: o.str(['name', 'fullName']),
            role: o.str(['role', 'profession']),
            about: o.str(['about', 'bio']),
            photoUrl: o.strOrNull(['photoUrl', 'avatarUrl']),
            experienceYears: o.number([
              'experienceYears',
              'yearsOfExperience',
            ]).toInt(),
            languages: _strings(o.any(['languages'])),
            highlights: _strings(o.any(['highlights'])),
          ),
          _ => null,
        },
        assistantPhone: m.strOrNull(['assistantPhone', 'storePhone']),
      );
    } on DesignerNotFoundException {
      rethrow;
    } catch (_) {
      throw DesignerNotFoundException(id);
    }
  }

  Future<int?> _postCount() async {
    try {
      final json = await _api.get(
        '${ApiDesignerStore.base}/posts',
        query: const {'limit': '50'},
      );
      // Picture posts only: video posts are reels (counted under Reels),
      // like the dashboard's Posts / Reels numbers.
      final list = json is List
          ? [
              for (final p in json)
                if (p is Map<String, dynamic>) ApiMap(p),
            ]
          : ApiMap(json as Map<String, dynamic>)
                .list(['posts', 'items', 'data']);
      return list.where((p) => p.list(['videos']).isEmpty).length;
    } catch (_) {
      return null;
    }
  }

  Future<int?> _followers(String id) async {
    try {
      final json = await _api.get('/api/stores/$id/social');
      return ApiMap(json as Map<String, dynamic>)
          .number(['followerCount', 'followersCount', 'followers'])
          .toInt();
    } catch (_) {
      return null;
    }
  }

  static Future<T> _or<T>(Future<T> call, T fallback) async {
    try {
      return await call;
    } catch (_) {
      return fallback;
    }
  }
}
