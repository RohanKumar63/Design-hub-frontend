import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/location/customer_position.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/session/session.dart';
import '../../../designer/content/data/api_store_posts.dart';
import '../../../reporting/data/api_report_repository.dart';
import '../../../reporting/domain/content_report.dart';
import '../../rewards/data/api_wallet_repository.dart';
import '../domain/feed_models.dart';
import 'mock_feed_repository.dart';

/// Feed against the server:
/// - the Feed page: `GET /api/stores/feed` (photo posts of every store,
///   nearest first from the customer's position: live location, else the
///   chosen city's centre). One request fills every chip: For You = as
///   sent, Following = followed stores only, Trending = most liked,
///   Bridal / Festive / Casual = that hashtag or store category;
/// - a store's Post tab ([loadDesignerPosts]): its picture posts from
///   [ApiStorePosts] (video posts are reels and show under Reels);
/// - like / unlike: `PUT` / `DELETE /api/stores/{designerId}/posts/{id}/like`.
///
/// Saves and reports have no server route yet (kept on the phone).
class ApiFeedRepository extends MockFeedRepository {
  ApiFeedRepository(this._posts, {required super.follows})
    : super(simulateEmpty: true);

  final ApiStorePosts _posts;

  ApiClient get _api => _posts.api;

  /// Who owns each loaded post (the like route needs it).
  final _owners = <String, String>{};
  final Map<String, Set<String>> _savedByUser = {};

  /// Posts asked per load (server max 50).
  static const feedLimit = 50;

  static String? _savedKey() {
    if (!Session.isSignedIn || Session.isGuest) return null;
    final id = Session.user?.id.trim() ?? '';
    return id.isEmpty ? null : 'saved_posts_v1_$id';
  }

  Future<Set<String>> _savedIds() async {
    final key = _savedKey();
    if (key == null) return const {};
    final cached = _savedByUser[key];
    if (cached != null) return cached;
    try {
      final prefs = await SharedPreferences.getInstance();
      final loaded = (prefs.getStringList(key) ?? const <String>[]).toSet();
      return _savedByUser[key] = loaded;
    } catch (_) {
      return const {};
    }
  }

  @override
  Future<void> setSaved(String postId, {required bool saved}) async {
    final key = _savedKey();
    if (key == null) return super.setSaved(postId, saved: saved);
    final set = {...await _savedIds()};
    saved ? set.add(postId) : set.remove(postId);
    _savedByUser[key] = set;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(key, set.toList(growable: false));
    } catch (_) {
      // Kept in memory for the current run.
    }
  }

  @override
  Future<FeedPage> loadFeed(FeedFilter filter) async {
    // The followed row never blocks the posts.
    final (followed, rawAll, savedIds) = await (
      follows.loadFollowedStores().catchError(
        (Object _) => const <FollowedDesigner>[],
      ),
      _feed(),
      _savedIds(),
    ).wait;
    final all = [
      for (final p in rawAll)
        savedIds.contains(p.id) ? p.copyWith(saved: true) : p,
    ];
    final followingIds = {for (final d in followed) d.id};
    bool about(FeedPost p, String word) {
      final w = word.toLowerCase();
      return p.tags.any((t) => t.toLowerCase() == w) ||
          p.category.toLowerCase().contains(w);
    }

    final posts = switch (filter) {
      FeedFilter.forYou => all,
      FeedFilter.following => [
        for (final p in all)
          if (followingIds.contains(p.designerId)) p,
      ],
      FeedFilter.trending => [
        ...all,
      ]..sort((a, b) => b.likeCount.compareTo(a.likeCount)),
      _ => [
        for (final p in all)
          if (about(p, filter.label)) p,
      ],
    };
    return FeedPage(followed: followed, posts: posts);
  }

  /// `GET /api/stores/feed`; a server without the route = no posts.
  Future<List<FeedPost>> _feed() async {
    LatLng? here;
    try {
      here = await CustomerPosition.of();
    } catch (_) {}
    final Object? json;
    try {
      json = await _api.get(
        '/api/stores/feed',
        query: {
          'page': '1',
          'limit': '$feedLimit',
          if (here != null) ...{
            'latitude': here.latitude.toStringAsFixed(6),
            'longitude': here.longitude.toStringAsFixed(6),
          },
        },
      );
    } on ApiException catch (e) {
      if (e.status == 404) return const [];
      rethrow;
    }
    final posts = feedFromJson(json);
    for (final p in posts) {
      _owners[p.id] = p.designerId;
    }
    return posts;
  }

  /// Reads `GET /api/stores/feed` → `{ posts: [{ id, caption, hashtags,
  /// createdAt, images: [{ url }], designer: { designerId, businessName,
  /// displayName, category, profilePhotoUrl }, distanceText, likesCount,
  /// likedByMe }] }` (public for tests). Posts without pictures are skipped.
  static List<FeedPost> feedFromJson(Object? json) {
    if (json is! Map<String, dynamic>) return const [];
    final posts = <FeedPost>[];
    for (final p in ApiMap(json).unwrap('data').list(['posts', 'feed'])) {
      final id = p.str(['postId', 'id']);
      final urls = [
        for (final img in p.list(['images']))
          if (img.str(['url']) case final u when u.isNotEmpty) u,
      ];
      if (urls.isEmpty && p.any(['primaryImage']) is Map<String, dynamic>) {
        final u = p.unwrap('primaryImage').str(['url']);
        if (u.isNotEmpty) urls.add(u);
      }
      if (id.isEmpty || urls.isEmpty) continue;
      final d = p.unwrap('designer');
      final name = d.str(['businessName', 'displayName']);
      final distance = p.str(['distanceText']);
      posts.add(
        FeedPost(
          id: id,
          designerId: d.str(['designerId', 'id']),
          handle: ApiStorePosts.handleOf(name),
          avatarUrl: d.strOrNull(['profilePhotoUrl']),
          createdAt: p.date(['createdAt']) ?? DateTime.now(),
          mediaUrls: urls,
          // The server sends no picture sizes: square, like the grid.
          mediaAspectRatio: 1,
          likeCount: p.number(['likesCount', 'likeCount']).toInt(),
          title: '',
          caption: p.str(['caption']),
          tags: [
            for (final t in (p.any(['hashtags']) as List?) ?? const [])
              '$t'.replaceFirst('#', ''),
          ],
          liked: p.any(['likedByMe', 'isLiked']) == true,
          distanceText: distance.isNotEmpty
              ? distance
              : d.str(['distanceText']),
          category: d.str(['category']),
        ),
      );
    }
    return posts;
  }

  @override
  Future<List<FeedPost>> loadDesignerPosts(String designerId) async {
    final (rows, savedIds) = await (_posts.load(designerId), _savedIds()).wait;
    final name = ApiStorePosts.isOwn(designerId)
        ? await _posts.ownStoreName()
        : '';
    return [
      for (final r in rows)
        if (!r.isReel && r.imageUrls.isNotEmpty)
          () {
            _owners[r.id] = r.designerId;
            return FeedPost(
              id: r.id,
              designerId: r.designerId,
              handle: ApiStorePosts.handleOf(name),
              avatarUrl: null,
              createdAt: r.createdAt,
              mediaUrls: r.imageUrls,
              // The server does not send picture sizes: square, like the grid.
              mediaAspectRatio: 1,
              likeCount: r.likeCount,
              title: '',
              caption: r.caption,
              tags: r.hashtags,
              liked: r.liked,
              saved: savedIds.contains(r.id),
            );
          }(),
    ];
  }

  @override
  Future<void> setLiked(String postId, {required bool liked}) async {
    final owner = _owners[postId];
    if (owner == null) return super.setLiked(postId, liked: liked);
    final path = '/api/stores/$owner/posts/$postId/like';
    if (liked) {
      final json = await _api.put(path);
      ApiWalletRepository.recordLikeEarn(postId, json);
    } else {
      await _api.delete(path);
    }
  }

  @override
  Future<void> reportPost(String postId, String reason) async {
    final owner = _owners[postId];
    if (owner == null) return super.reportPost(postId, reason);
    await ApiReportRepository(_api).submitReport(
      designerId: owner,
      postId: postId,
      contentType: ReportContentType.post,
      request: ReportRequest(reason: reason),
    );
  }
}
