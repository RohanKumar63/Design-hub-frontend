import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/session/session.dart';
import '../../../../core/session/user_role.dart';
import '../../store_setup/data/api_designer_store.dart';

/// One post of a store as the server sends it. On the server a reel is a
/// post with a video, so [videoUrls] non-empty = a reel.
class StorePostRow {
  const StorePostRow({
    required this.id,
    required this.designerId,
    required this.caption,
    required this.hashtags,
    required this.createdAt,
    required this.likeCount,
    required this.liked,
    required this.imageUrls,
    required this.videoUrls,
  });

  final String id;
  final String designerId;
  final String caption;
  final List<String> hashtags;
  final DateTime createdAt;
  final int likeCount;
  final bool liked;
  final List<String> imageUrls;
  final List<String> videoUrls;

  bool get isReel => videoUrls.isNotEmpty;
}

/// A store's posts and reels from the server, newest first:
/// - the signed-in designer's own store: `GET /api/designer/store/posts`;
/// - any other store: `GET /api/stores/{designerId}/posts` (public).
///
/// Used by the store's Post tab ([ApiFeedRepository]) and its reels
/// ([ApiReelRepository]), so what a designer publishes shows on their store.
class ApiStorePosts {
  ApiStorePosts(this._store);

  final ApiDesignerStore _store;

  ApiClient get api => _store.api;

  /// The signed-in designer's id (the server's user id), else `null`.
  static String? get ownId {
    final u = Session.user;
    if (u == null || u.role != UserRole.designer) return null;
    return u.designerId ?? u.id;
  }

  static bool isOwn(String designerId) => designerId == ownId;

  Future<List<StorePostRow>> load(String designerId) async {
    final own = isOwn(designerId);
    final json = await api.get(
      own ? '${ApiDesignerStore.base}/posts' : '/api/stores/$designerId/posts',
      query: const {'limit': '50'},
    );
    return rowsFromJson(json, designerId: designerId, own: own);
  }

  /// The store's name (own store only; `''` when it cannot be read).
  Future<String> ownStoreName() async {
    try {
      final s = await _store.load();
      final info = s.unwrap('basicInfo');
      final name = info.str(['businessName', 'storeName', 'name']);
      return name.isNotEmpty ? name : s.str(['businessName', 'storeName']);
    } catch (_) {
      return Session.user?.fullName ?? '';
    }
  }

  /// Rows from `[...]`, `{ posts: [...] }`, `{ items }` or `{ data }`
  /// (public for tests). Pictures and videos without a `url` get the
  /// server's file path for their id.
  static List<StorePostRow> rowsFromJson(
    Object? json, {
    required String designerId,
    required bool own,
  }) {
    final posts = switch (json) {
      final List l => [
        for (final p in l)
          if (p is Map<String, dynamic>) ApiMap(p),
      ],
      final Map<String, dynamic> m => ApiMap(
        m,
      ).unwrap('data').list(['posts', 'items', 'data']),
      _ => const <ApiMap>[],
    };
    String file(String postId, String kind, ApiMap f) {
      final url = f.str(['url', '${kind}Url', 'path']);
      if (url.isNotEmpty) return url;
      final id = f.str(['${kind}Id', 'id', 'fileName']);
      return own
          ? '${ApiDesignerStore.base}/posts/${kind}s/$id'
          : '/api/stores/$designerId/posts/$postId/${kind}s/$id';
    }

    final rows = [
      for (final p in posts)
        if (p.str(['id', 'postId']) case final id when id.isNotEmpty)
          StorePostRow(
            id: id,
            designerId: designerId,
            caption: p.str(['caption']),
            hashtags: [
              for (final t
                  in (p.any(['hashtags', 'tags']) as List?) ?? const [])
                '$t'.replaceFirst('#', ''),
            ],
            createdAt: p.date(['createdAt', 'created_at']) ?? DateTime.now(),
            likeCount: p.number(['likeCount', 'likesCount', 'likes']).toInt(),
            liked: p.any(['isLiked', 'liked', 'likedByMe']) == true,
            imageUrls: [
              for (final i in p.list(['images'])) file(id, 'image', i),
            ],
            videoUrls: [
              for (final v in p.list(['videos'])) file(id, 'video', v),
            ],
          ),
    ];
    rows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return rows;
  }

  /// Display handle from a store name: "Aarna Couture" → "aarnacouture".
  static String handleOf(String name) =>
      name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
}
