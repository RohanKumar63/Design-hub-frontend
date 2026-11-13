import '../../designer/content/data/api_store_posts.dart';
import '../domain/reel.dart';
import 'mock_reel_repository.dart';

/// Reels against the server. On the server a reel is a post with a video,
/// so a store's reels ([DesignerReels], the designer's own [MyReels]) are
/// its video posts from [ApiStorePosts]:
/// - delete: `DELETE /api/designer/store/posts/{id}` (own reels only);
/// - like: `PUT` / `DELETE /api/stores/{designerId}/posts/{id}/like`.
///
/// The Reels tab of every designer ([AllReels]) has no server route yet
/// and starts empty (never sample reels).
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

  @override
  Future<void> setLiked(String reelId, {required bool liked}) async {
    final owner = _owners[reelId];
    if (owner == null) return super.setLiked(reelId, liked: liked);
    final path = '/api/stores/$owner/posts/$reelId/like';
    liked ? await _posts.api.put(path) : await _posts.api.delete(path);
  }

  @override
  Future<void> delete(String reelId) =>
      _posts.api.delete('/api/designer/store/posts/$reelId');
}
