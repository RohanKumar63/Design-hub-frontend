import '../../../../core/location/customer_position.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/session/session.dart';
import '../../../../core/session/user_role.dart';
import '../../../designer/content/data/api_store_posts.dart';
import '../../../designer/content/domain/content_models.dart';
import '../../../designer/portfolio/domain/designer_portfolio.dart';
import '../../../designer/profile/domain/designer_profile.dart' as own;
import '../../../designer/profile/domain/designer_profile_repository.dart';
import '../../../designer/services/domain/designer_service.dart' as own;
import '../../../designer/store_setup/data/api_designer_store.dart';
import '../domain/designer_profile.dart';
import 'public_store_lists.dart';
import '../domain/designer_repository.dart';

/// Store pages from the server.
///
/// - **The signed-in designer's own store** (View Store, Store is Live,
///   My Store): built from what the designer manages on the server:
///   `GET /api/designer/store` (name, category, tagline, address),
///   `GET /api/designer/profile` (bio, photo, banner, links), their active
///   collections, portfolio, reels, post count and followers.
/// - **Any other store**: the public `GET /api/stores/{id}` (+ its
///   `/posts` and `/social`); see [_publicStore].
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
    final exp = await _or<DesignerExpertise?>(
      profile.loadExpertise(),
      null,
    );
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
    final social = await _social(id);

    final name = text(['businessName', 'storeName', 'name']);
    final category = text(['category']);
    final address = text(['studioAddress', 'address']);
    final years = info.number(['yearsOfExperience']).toInt();
    final bio = me?.bio ?? '';
    final expAbout = exp?.about.trim() ?? '';
    final ownerAbout = expAbout.isNotEmpty ? expAbout : bio;
    final expYears = exp?.experienceYears ?? 0;
    final ownerYears = expYears > 0 ? expYears : years;
    final ownerSpecializations =
        (exp != null && exp.specializations.isNotEmpty)
            ? exp.specializations
            : [if (category.isNotEmpty) category];
    final awardItems = (exp?.awards.trim().isNotEmpty ?? false)
        ? exp!.awards
              .split(RegExp(r'[\n,]+'))
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList()
        : const <String>[];
    final baseHighlights = _strings(
      info.any(['highlights']) ?? s.any(['highlights']),
    );
    final ownerHighlights = [
      ...baseHighlights,
      for (final a in awardItems)
        if (!baseHighlights.contains(a)) a,
    ];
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
      followerCount: social.count ?? 0,
      owner: me == null
          ? null
          : StoreOwner(
              name: me.fullName,
              role: me.profession,
              about: ownerAbout,
              photoUrl: me.avatarUrl,
              experienceYears: ownerYears,
              languages: exp?.languages ?? const [],
              skills: exp?.skills ?? const [],
              specializations: ownerSpecializations,
              highlights: ownerHighlights,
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

  /// Another designer's store, from the public routes:
  /// - `GET /api/stores/{id}`: name, category, tagline, address, photo,
  ///   banner, `yearsOfExperience` and `personalInfo` (displayName,
  ///   profession, bio, website, facebook / pinterest / other links);
  ///   New Arrivals + Collection via [PublicStoreLists] (in this answer, else
  ///   `GET /api/stores/{id}/services` and `/portfolio`);
  /// - `GET /api/stores/{id}/posts`: reels (video posts) and the post count;
  /// - `GET /api/stores/{id}/social`: followers.
  ///
  /// A store the server doesn't know is "not found" (never sample data).
  Future<DesignerProfile> _publicStore(String id) async {
    try {
      final (storeJson, rows, social, here) = await (
        _api.get('/api/stores/$id'),
        _or<List<StorePostRow>?>(ApiStorePosts(store).load(id), null),
        _social(id),
        _or<LatLng?>(CustomerPosition.of(), null),
      ).wait;
      final m = ApiMap(storeJson as Map<String, dynamic>).unwrap('store');
      final info = m.unwrap('basicInfo');
      final person = m.unwrap('personalInfo');
      String text(List<String> keys) =>
          info.str(keys).isNotEmpty ? info.str(keys) : m.str(keys);
      final name = text(['businessName', 'storeName', 'name']);
      if (name.isEmpty) throw DesignerNotFoundException(id);
      final category = text(['category']);
      final lat = _coord(m, 'latitude');
      final lng = _coord(m, 'longitude');
      // The server sends no distance here: from the customer to the pin.
      final serverKm = m.number(['distanceKm', 'distance']).toDouble();
      final km = serverKm > 0 || here == null || lat == null || lng == null
          ? serverKm
          : CustomerPosition.kmBetween(here, (latitude: lat, longitude: lng));
      final (newArrivals, collection) = await (
        PublicStoreLists.services(_api, id, m),
        PublicStoreLists.portfolio(_api, id, m),
      ).wait;
      final bio = person.str(['bio', 'about']).isNotEmpty
          ? person.str(['bio', 'about'])
          : text(['bio', 'about']);
      final logo = m.strOrNull(['profilePhotoUrl', 'photoUrl', 'logoUrl']);
      final years = (info.any(['yearsOfExperience']) != null ? info : m).number(
        ['yearsOfExperience'],
      ).toInt();
      String? link(String key) => switch (person.str([key])) {
        '' => null,
        final url => url,
      };
      return DesignerProfile(
        id: id,
        name: name,
        isVerified: m.any(['isVerified', 'verified']) == true,
        rating: m.number(['rating']).toDouble(),
        reviewCount: m.number(['reviewCount']).toInt(),
        distanceKm: km,
        area: text(['area', 'city', 'address', 'studioAddress', 'location']),
        bio: bio,
        tagline: text(['tagline']),
        bannerUrl: m.strOrNull([
          'profileBannerUrl',
          'bannerUrl',
          'coverImageUrl',
        ]),
        logoUrl: logo,
        categories: [if (category.isNotEmpty) category],
        opensAt: null,
        closesAt: null,
        address: text(['studioAddress', 'address']),
        latitude: lat,
        longitude: lng,
        driveMinutes: m.number(['driveMinutes']).toInt(),
        promoUrl: null,
        services: [
          for (final c in newArrivals)
            if (_isPublicServiceVisible(c))
              DesignerService(
              id: c.str(['id', 'serviceId', 'collectionId']),
              title: c.str(['title', 'name']),
              price: c.number(['price', 'priceFrom']),
              priceMax: switch (c.number([
                'priceMax',
                'priceTo',
                'maxPrice',
                'price_max',
              ])) {
                0 => null,
                final n => n,
              },
              turnaroundDays:
                  int.tryParse(
                    RegExp(r'\d+').firstMatch(c.str(['deliveryTime']))?[0] ??
                        '',
                  ) ??
                  0,
              imageUrl: PublicStoreLists.imageUrls(c).firstOrNull,
              description: c.str(['description']),
              badge: c.strOrNull(['badge', 'category']),
              photoUrls: PublicStoreLists.imageUrls(c),
            ),
        ],
        // One tile per category, as on the designer's own store.
        portfolio: [
          for (final cat in collection)
            if (PublicStoreLists.imageUrls(cat) case final urls
                when urls.isNotEmpty)
              PortfolioItem(
                id: cat.str(['id', 'category']),
                collectionId: cat.str(['id', 'category']),
                title: cat.str(['category', 'title', 'name']),
                imageUrl: urls.first,
                photoCount: urls.length,
              ),
        ],
        // On the server a reel is a post with a video.
        reels: [
          for (final r in rows ?? const <StorePostRow>[])
            if (r.isReel)
              DesignerReel(
                id: r.id,
                title: r.caption,
                tag: category,
                views: 0,
                thumbnailUrl: r.imageUrls.firstOrNull,
                postedAt: r.createdAt,
              ),
        ],
        // Picture posts only, like the designer's own store.
        postCount: rows != null
            ? rows.where((r) => !r.isReel).length
            : m.number(['postsCount', 'postCount']).toInt(),
        followerCount:
            social.count ?? m.number(['followerCount', 'followersCount']).toInt(),
        followedByMe:
            social.followedByMe ??
            (m.any(['followedByMe']) is bool
                ? m.any(['followedByMe']) as bool
                : null),
        // "About the Designer": an `owner` object, else `personalInfo`.
        owner: switch (m.any(['owner']) is Map<String, dynamic>
            ? m.unwrap('owner')
            : null) {
          final o? when o.str(['name', 'fullName']).isNotEmpty => () {
            final oAbout = o.str(['about', 'bio']);
            final oYears = o.number([
              'experienceYears',
              'yearsOfExperience',
            ]).toInt();
            final oSpecs = _strings(
              o.any(['specializations']) ?? m.any(['specializations']),
            );
            return StoreOwner(
              name: o.str(['name', 'fullName']),
              role: o.str(['role', 'profession']),
              about: oAbout.isNotEmpty ? oAbout : bio,
              photoUrl: o.strOrNull(['photoUrl', 'avatarUrl']),
              experienceYears: oYears > 0 ? oYears : years,
              languages: _strings(
                o.any(['languages']) ?? m.any(['languages']),
              ),
              skills: _strings(o.any(['skills']) ?? m.any(['skills'])),
              specializations: oSpecs.isNotEmpty
                  ? oSpecs
                  : [if (category.isNotEmpty) category],
              highlights: _strings(
                o.any(['highlights', 'awards']) ??
                    m.any(['highlights', 'awards']),
              ),
            );
          }(),
          _ when person.str(['displayName', 'fullName']).isNotEmpty => () {
            final pSpecs = _strings(
              person.any(['specializations']) ?? m.any(['specializations']),
            );
            return StoreOwner(
              name: person.str(['displayName', 'fullName']),
              role: person.str(['profession']),
              about: bio,
              photoUrl: logo,
              experienceYears: years,
              languages: _strings(
                person.any(['languages']) ?? m.any(['languages']),
              ),
              skills: _strings(
                person.any(['skills']) ?? m.any(['skills']),
              ),
              specializations: pSpecs.isNotEmpty
                  ? pSpecs
                  : [if (category.isNotEmpty) category],
              highlights: _strings(
                person.any(['highlights', 'awards']) ??
                    m.any(['highlights', 'awards']),
              ),
            );
          }(),
          _ => null,
        },
        socialLinks: [
          for (final (key, kind) in const [
            ('facebookUrl', SocialNetworkKind.facebook),
            ('pinterestUrl', SocialNetworkKind.pinterest),
            ('otherUrl', SocialNetworkKind.other),
            ('website', SocialNetworkKind.website),
          ])
            if (link(key) case final url?)
              StoreSocialLink(network: kind, url: url),
        ],
        assistantPhone:
            m.strOrNull(['assistantPhone', 'storePhone']) ??
            person.strOrNull(['assistantPhone', 'storePhone']),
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

  Future<({int? count, bool? followedByMe})> _social(String id) async {
    try {
      final json = await _api.get('/api/stores/$id/social');
      final m = ApiMap(json as Map<String, dynamic>);
      final followed = m.any(['followedByMe']);
      return (
        count: m.number(['followerCount', 'followersCount', 'followers']).toInt(),
        followedByMe: followed is bool ? followed : null,
      );
    } catch (_) {
      return (count: null, followedByMe: null);
    }
  }

  static bool _isPublicServiceVisible(ApiMap c) {
    final activeFlag = c.any(['isActive', 'active']);
    if (activeFlag is bool) return activeFlag;
    final status = c.str(['status']).trim().toLowerCase();
    return status != 'inactive' && status != 'hidden' && status != 'draft';
  }

  static Future<T> _or<T>(Future<T> call, T fallback) async {
    try {
      return await call;
    } catch (_) {
      return fallback;
    }
  }
}
