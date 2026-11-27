import '../../../core/location/customer_position.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_json.dart';
import '../../designer/content/data/api_store_posts.dart';
import '../../reporting/data/api_report_repository.dart';
import '../../reporting/domain/content_report.dart';
import '../../user/rewards/data/api_wallet_repository.dart';
import '../domain/reel.dart';
import 'mock_reel_repository.dart';

/// Reels against the server. On the server a reel is a post with a video,
/// so a store's reels ([DesignerReels], the designer's own [MyReels]) are
/// its video posts from [ApiStorePosts]:
/// - delete: `DELETE /api/designer/store/posts/{id}` (own reels only);
/// - like: `PUT` / `DELETE /api/stores/{designerId}/posts/{id}/like`.
///
/// The Reels tab of every designer ([AllReels]): `GET /api/stores/reels`
/// (nearest store first, from the customer's position: live location, else
/// the chosen city's centre; no position = newest first), paged with
/// `page` / `limit`. A server without the route = no reels (never sample
/// reels).
class ApiReelRepository extends MockReelRepository {
  ApiReelRepository(this._posts) : super(simulateEmpty: true);

  final ApiStorePosts _posts;

  /// Who owns each loaded reel (the like route needs it).
  final _owners = <String, String>{};

  @override
  Future<ReelPage> loadReels(
    ReelScope scope, {
    String? startReelId,
    String? cursor,
  }) async {
    if (scope is AllReels) return _feed(page: cursor, startReelId: startReelId);
    final designerId = switch (scope) {
      AllReels() => null,
      DesignerReels(:final designerId) => designerId,
      MyReels() => ApiStorePosts.ownId,
    };
    if (designerId == null) {
      return super.loadReels(scope, startReelId: startReelId, cursor: cursor);
    }
    final rows = await _posts.load(designerId);
    final name = ApiStorePosts.isOwn(designerId)
        ? await _posts.ownStoreName()
        : '';
    var all = [
      for (final r in rows)
        if (r.isReel)
          Reel(
            id: r.id,
            designerId: designerId,
            designerName: name,
            designerHandle: ApiStorePosts.handleOf(name),
            designerAvatarUrl: null,
            isVerified: false,
            posterUrl: r.imageUrls.firstOrNull,
            videoUrl: r.videoUrls.first,
            caption: r.caption,
            hashtags: r.hashtags,
            likeCount: r.likeCount,
            isLiked: r.liked,
            views: 0,
          ),
    ];
    for (final r in all) {
      _owners[r.id] = designerId;
    }
    if (startReelId != null) {
      final i = all.indexWhere((r) => r.id == startReelId);
      if (i > 0) all = all.sublist(i);
    }
    final from = int.tryParse(cursor ?? '') ?? 0;
    final to = (from + pageSize).clamp(0, all.length);
    return ReelPage(
      reels: from >= all.length ? const [] : all.sublist(from, to),
      nextCursor: to < all.length ? '$to' : null,
    );
  }

  /// Reels per page of the feed (server max 50).
  static const feedPageSize = 20;

  Future<ReelPage> _feed({String? page, String? startReelId}) async {
    final n = int.tryParse(page ?? '') ?? 1;
    LatLng? here;
    try {
      here = await CustomerPosition.of();
    } catch (_) {}
    final Object? json;
    try {
      json = await _posts.api.get(
        '/api/stores/reels',
        query: {
          'page': '$n',
          'limit': '$feedPageSize',
          if (here != null) ...{
            'latitude': here.latitude.toStringAsFixed(6),
            'longitude': here.longitude.toStringAsFixed(6),
          },
        },
      );
    } on ApiException catch (e) {
      if (e.status == 404) return const ReelPage(reels: []);
      rethrow;
    }
    var reels = feedFromJson(json);
    for (final r in reels) {
      _owners[r.id] = r.designerId;
    }
    if (startReelId != null && n == 1) {
      final i = reels.indexWhere((r) => r.id == startReelId);
      if (i > 0) reels = reels.sublist(i);
    }
    final more =
        json is Map<String, dynamic> &&
        ApiMap(json).unwrap('pagination').any(['hasMore']) == true;
    return ReelPage(reels: reels, nextCursor: more ? '${n + 1}' : null);
  }

  /// Reads `GET /api/stores/reels` → `{ reels: [{ id, caption, hashtags,
  /// video: { url }, designer: { designerId, businessName, displayName,
  /// profilePhotoUrl }, distanceText, likesCount, likedByMe }] }` (public
  /// for tests). Reels without a video are skipped.
  static List<Reel> feedFromJson(Object? json) {
    if (json is! Map<String, dynamic>) return const [];
    final reels = <Reel>[];
    for (final r in ApiMap(json).unwrap('data').list(['reels'])) {
      final id = r.str(['postId', 'id']);
      final video = r.any(['video']) is Map<String, dynamic>
          ? r.unwrap('video').str(['url'])
          : '';
      if (id.isEmpty || video.isEmpty) continue;
      final d = r.unwrap('designer');
      final distance = r.str(['distanceText']);
      reels.add(
        Reel(
          id: id,
          designerId: d.str(['designerId', 'id']),
          designerName: d.str(['businessName', 'displayName']),
          designerHandle: ApiStorePosts.handleOf(
            d.str(['displayName', 'businessName']),
          ),
          designerAvatarUrl: d.strOrNull(['profilePhotoUrl']),
          isVerified: d.any(['isVerified']) == true,
          posterUrl: r.strOrNull(['posterUrl', 'thumbnailUrl']),
          videoUrl: video,
          caption: r.str(['caption']),
          hashtags: [
            for (final t in (r.any(['hashtags']) as List?) ?? const [])
              '$t'.replaceFirst('#', ''),
          ],
          likeCount: r.number(['likesCount', 'likeCount']).toInt(),
          isLiked: r.any(['likedByMe', 'isLiked']) == true,
          views: r.number(['views', 'viewCount']).toInt(),
          distanceText: distance.isNotEmpty
              ? distance
              : d.str(['distanceText']),
        ),
      );
    }
    return reels;
  }

  @override
  Future<void> setLiked(String reelId, {required bool liked}) async {
    final owner = _owners[reelId];
    if (owner == null) return super.setLiked(reelId, liked: liked);
    final path = '/api/stores/$owner/posts/$reelId/like';
    if (liked) {
      final json = await _posts.api.put(path);
      ApiWalletRepository.recordLikeEarn(reelId, json);
    } else {
      await _posts.api.delete(path);
    }
  }

  @override
  Future<void> delete(String reelId) =>
      _posts.api.delete('/api/designer/store/posts/$reelId');

  @override
  Future<void> report(String reelId) async {
    final owner = _owners[reelId];
    if (owner == null) return super.report(reelId);
    await ApiReportRepository(_posts.api).submitReport(
      designerId: owner,
      postId: reelId,
      contentType: ReportContentType.reel,
      request: const ReportRequest(reason: 'INAPPROPRIATE'),
    );
  }
}
