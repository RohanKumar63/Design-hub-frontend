import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/session/session.dart';
import '../../content/domain/content_models.dart';
import '../../store_setup/data/api_designer_store.dart';
import '../../store_setup/data/store_setup_draft_store.dart';
import '../../store_setup/domain/store_setup_repository.dart';
import '../domain/designer_dashboard.dart';
import 'mock_designer_dashboard_repository.dart';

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
///   admin content (Admin → Designer slider / Tip card), read from
///   `GET /api/designer/dashboard`. Until that route exists (404 or
///   unreadable) the app's built-in slides and tip show. `tip: null` from
///   the server hides the card; promos with an unknown `action` are
///   skipped.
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
      promos: admin?.promos ?? MockDesignerDashboardRepository.promos,
      tip: admin == null ? MockDesignerDashboardRepository.tip : admin.tip,
    );
  }

  /// `GET /api/designer/dashboard` → `promos` + `tip`; `null` when the
  /// route is missing or unreadable (the built-in ones show).
  Future<({List<DashboardPromo> promos, DashboardPromo? tip})?>
  _adminContent() async {
    try {
      final json = await store.api.get('/api/designer/dashboard');
      if (json is! Map<String, dynamic>) return null;
      return adminContentFromJson(ApiMap(json).unwrap('data'));
    } catch (_) {
      return null;
    }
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
    final action = DashboardAction.values
        .where((a) => a.name == p.str(['action']))
        .firstOrNull;
    if (action == null) return null;
    return DashboardPromo(
      id: p.str(['id', '_id']),
      title: p.str(['title']),
      subtitle: p.str(['subtitle']),
      buttonLabel: p.str(['buttonLabel']),
      action: action,
      imageUrl: p.strOrNull(['imageUrl', 'image']),
    );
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
