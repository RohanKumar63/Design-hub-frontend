import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/session/session.dart';
import '../../content/domain/content_models.dart';
import '../../store_setup/data/api_designer_store.dart';
import '../../store_setup/data/store_setup_draft_store.dart';
import '../../store_setup/domain/store_setup_repository.dart';
import '../domain/designer_dashboard.dart';

/// The dashboard for a real (API) designer: only their own store data, no
/// sample store, bookings or followers.
///
/// - Store not set up yet ([StoreSetupRepository.needsSetup], or a 404
///   for the store, or the server unreachable while an unpublished setup
///   is saved on this phone) → [StoreNotSetUpException]: the app opens
///   store setup.
/// - Name, tagline, banner and verified badge come from
///   `GET /api/designer/store`; post and reel counts from
///   `GET /api/designer/store/posts` (a reel = a video post); followers
///   from `GET /api/stores/{designerId}/social`.
/// - No booking or analytics API yet: no upcoming bookings, no booking
///   chart, zero views / followers until the server sends them.
/// - The carousel (`promos`) and the "Grow your brand" card (`tip`) are
///   admin content (Admin → Designer slider / Tip card): `GET
///   /api/designer-slides` and `GET /api/designer-slides/tip` (or
///   `promos` / `tip` of `GET /api/designer/dashboard` if it sends them).
///   Nothing readable → no slides and no tip (never built-in ones). A
///   slide whose button target is unknown is skipped.
class ApiDesignerDashboardRepository implements DesignerDashboardRepository {
  const ApiDesignerDashboardRepository({
    required this.store,
    required this.setup,
    required this.content,
  });

  final ApiDesignerStore store;
  final StoreSetupRepository setup;
  final ContentRepository content;

  @override
  Future<DesignerDashboard> loadDashboard() async {
    await _checkSetUp();
    final ApiMap s;
    try {
      s = await store.load();
    } on ApiException catch (e) {
      if (e.status == 404) throw const StoreNotSetUpException();
      rethrow;
    }
    final info = s.unwrap('basicInfo');
    String text(List<String> keys) =>
        info.str(keys).isNotEmpty ? info.str(keys) : s.str(keys);
    final reels = await content.loadMyReels().catchError(
      (Object _) => const <ContentSummary>[],
    );
    final allPosts = await _ownPosts();
    final posts = allPosts == null
        ? s.list(['posts']).length
        : allPosts - reels.length;
    final followers = await _followers();
    final admin = await _adminContent();
    final first = Session.fullName.trim().split(RegExp(r'\s+')).first;
    return DesignerDashboard(
      store: StoreOverview(
        name: text(['businessName', 'storeName', 'name']),
        tagline: text(['tagline']).isEmpty ? null : text(['tagline']),
        bannerUrl:
            s.strOrNull(['bannerUrl', 'banner', 'coverImageUrl']) ??
            info.strOrNull(['bannerUrl', 'banner']),
        ownerFirstName: first,
        isVerified: s.any(['isVerified', 'verified']) == true,
      ),
      stats: StoreStats(
        posts: posts > 0
            ? posts
            : s.number(['postsCount', 'postCount', 'totalPosts']).toInt(),
        reels: reels.isNotEmpty
            ? reels.length
            : s.number(['reelsCount', 'reelCount', 'totalReels']).toInt(),
        totalViews: s.number(['totalViews', 'views']).toInt(),
        followers:
            followers ??
            s.number(['followers', 'followerCount', 'followersCount']).toInt(),
      ),
      upcomingBookings: const [],
      // Admin content only; none published (or no route yet) → none shown.
      promos: admin?.promos ?? const [],
      tip: admin?.tip,
    );
  }

  /// The admin's designer slider and tip card:
  /// - `GET /api/designer/dashboard` → `promos` + `tip`, when it sends them;
  /// - else `GET /api/designer-slides` (Admin → Designer slider) and
  ///   `GET /api/designer-slides/tip` (Admin → Tip card).
  /// `null` when nothing could be read (no promos or tip show).
  Future<({List<DashboardPromo> promos, DashboardPromo? tip})?>
  _adminContent() async {
    try {
      final json = await store.api.get('/api/designer/dashboard');
      if (json is Map<String, dynamic>) {
        final found = adminContentFromJson(ApiMap(json).unwrap('data'));
        if (found != null) return found;
      }
    } catch (_) {
      // Not on the server: the slider's own routes below.
    }
    Future<Object?> read(String path) async {
      try {
        return await store.api.get(path);
      } catch (_) {
        return null;
      }
    }

    final (slides, tip) = await (
      read('/api/designer-slides'),
      read('/api/designer-slides/tip'),
    ).wait;
    if (slides == null && tip == null) return null;
    return (
      promos: designerSlidesFromJson(slides),
      tip: designerTipFromJson(tip),
    );
  }

  /// `{ slides: [{ id, title, subtitle, buttonLabel, buttonOpens,
  /// imageUrl, isActive, showSlide, position }] }` (public for tests):
  /// shown slides in `position` order; unknown buttons are skipped.
  static List<DashboardPromo> designerSlidesFromJson(Object? json) {
    final list = switch (json) {
      final List<dynamic> l => [
        for (final s in l)
          if (s is Map<String, dynamic>) ApiMap(s),
      ],
      final Map<String, dynamic> m => ApiMap(
        m,
      ).unwrap('data').list(['slides', 'promos', 'items']),
      _ => const <ApiMap>[],
    };
    final shown = [
      for (final s in list)
        if (s.any(['isActive']) != false && s.any(['showSlide']) != false) s,
    ]..sort((a, b) => a.number(['position']).compareTo(b.number(['position'])));
    return [for (final s in shown) ?_promo(s)];
  }

  /// `{ tip: { id, title, content, buttonLabel, buttonOpens, isActive } }`
  /// (public for tests); `null` when off or missing (the card hides).
  static DashboardPromo? designerTipFromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final m = ApiMap(json).unwrap('data');
    final tip = m.json['tip'] is Map<String, dynamic> ? m.unwrap('tip') : m;
    if (tip.any(['isActive']) == false) return null;
    if (tip.str(['title']).isEmpty) return null;
    return _promo(tip);
  }

  /// Reads `promos` and `tip` (public for tests). `null` when the answer
  /// has neither field (an older server).
  static ({List<DashboardPromo> promos, DashboardPromo? tip})?
  adminContentFromJson(ApiMap m) {
    if (!m.json.containsKey('promos') && !m.json.containsKey('tip')) {
      return null;
    }
    final tip = m.json['tip'];
    return (
      promos: [
        for (final p in m.list(['promos'])) ?_promo(p),
      ],
      tip: tip is Map<String, dynamic> ? _promo(ApiMap(tip)) : null,
    );
  }

  static DashboardPromo? _promo(ApiMap p) {
    final action =
        DashboardAction.values
            .where((a) => a.name == p.str(['action']))
            .firstOrNull ??
        actionOf(p.str(['buttonOpens']));
    if (action == null) return null;
    return DashboardPromo(
      id: p.str(['id', '_id']),
      title: p.str(['title']),
      subtitle: p.str(['subtitle', 'content', 'body']),
      buttonLabel: p.str(['buttonLabel']),
      action: action,
      imageUrl: p.strOrNull(['imageUrl', 'image']),
    );
  }

  /// The admin panel's "Button opens" choice ("Create Reel",
  /// "Availability", "Bookings"…) → where the app goes; `null` = unknown.
  /// "Collection(s)" is the app's Collection tab (portfolio categories);
  /// "New Arrivals" / "Services" the New Arrivals tab.
  static DashboardAction? actionOf(String label) {
    final key = label.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
    return switch (key) {
      'createpost' ||
      'newpost' ||
      'post' ||
      'posts' => DashboardAction.createPost,
      'createreel' ||
      'newreel' ||
      'reel' ||
      'reels' => DashboardAction.createReel,
      'availability' ||
      'myavailability' ||
      'schedule' => DashboardAction.availability,
      'newarrivals' ||
      'newarrival' ||
      'services' ||
      'manageservices' ||
      'managestore' => DashboardAction.services,
      'collections' ||
      'collection' ||
      'mycollection' ||
      'portfolio' ||
      'myportfolio' => DashboardAction.portfolio,
      'bookings' ||
      'booking' ||
      'viewbookings' ||
      'managebookings' => DashboardAction.bookings,
      'tips' || 'help' || 'support' || 'helpsupport' => DashboardAction.tips,
      _ => null,
    };
  }

  /// How many posts (photo and video) the designer has published:
  /// `GET /api/designer/store/posts`. `null` when it can't be read.
  Future<int?> _ownPosts() async {
    try {
      final json = await store.api.get(
        '${ApiDesignerStore.base}/posts',
        query: const {'limit': '50'},
      );
      final list = json is List
          ? json
          : ApiMap(json as Map<String, dynamic>)
                .list(['posts', 'items', 'data']);
      return list.length;
    } catch (_) {
      return null;
    }
  }

  /// `GET /api/stores/{designerId}/social` → `followerCount`.
  Future<int?> _followers() async {
    final id = Session.user?.id;
    if (id == null || id.isEmpty) return null;
    try {
      final json = await store.api.get('/api/stores/$id/social');
      return ApiMap(json as Map<String, dynamic>)
          .number(['followerCount', 'followersCount', 'followers'])
          .toInt();
    } catch (_) {
      return null;
    }
  }

  Future<void> _checkSetUp() async {
    bool needs;
    try {
      needs = await setup.needsSetup();
    } catch (_) {
      await StoreSetupDraftStore.restore();
      if (StoreSetupDraftStore.hasDraft) throw const StoreNotSetUpException();
      return; // Unknown: try the store itself (404 = not set up).
    }
    if (needs) throw const StoreNotSetUpException();
  }
}
