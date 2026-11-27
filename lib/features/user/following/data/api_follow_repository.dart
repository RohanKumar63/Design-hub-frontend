import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/session/session.dart';
import '../../../designer/content/data/api_store_posts.dart';
import '../../feed/domain/feed_models.dart';
import '../domain/follow_repository.dart';

/// Follows on the server:
/// - follow / unfollow: `PUT` / `DELETE /api/stores/{designerId}/follow`;
/// - the followed stores: `GET /api/profile/following` (asked of the
///   backend; not built yet). Until it answers, the stores this customer
///   followed **on this phone** are remembered ([FollowedIdsStore]) and
///   each is checked with `GET /api/stores/{id}/social` (`followedByMe`),
///   so an unfollow elsewhere drops it; names and photos come from
///   `GET /api/stores/{id}`.
class ApiFollowRepository implements FollowRepository {
  ApiFollowRepository(this._api);

  final ApiClient _api;

  static String? get _userId => Session.user?.id;

  @override
  Future<Set<String>> loadFollowing() async => {
    for (final s in await loadFollowedStores()) s.id,
  };

  @override
  Future<List<FollowedDesigner>> loadFollowedStores() async {
    // A guest follows nobody (following needs an account).
    if (Session.isGuest) return const [];
    final fromServer = await _serverList();
    if (fromServer != null) {
      await FollowedIdsStore.save(_userId, [for (final s in fromServer) s.id]);
      return fromServer;
    }
    final ids = await FollowedIdsStore.load(_userId);
    final checked = await Future.wait(ids.map(_storeIfFollowed));
    final stores = [...checked.nonNulls];
    if (stores.length != ids.length) {
      await FollowedIdsStore.save(_userId, [for (final s in stores) s.id]);
    }
    return stores;
  }

  @override
  Future<FollowResult?> setFollowing(
    String designerId, {
    required bool follow,
  }) async {
    final path = '/api/stores/$designerId/follow';
    final json = follow ? await _api.put(path) : await _api.delete(path);
    FollowResult? result;
    if (json is Map<String, dynamic>) {
      final m = ApiMap(json).unwrap('data');
      final followed = m.any(['followedByMe', 'following']);
      final count = m.any(['followerCount', 'followersCount', 'followers']);
      if (followed is bool || count is num) {
        result = FollowResult(
          followedByMe: followed is bool ? followed : follow,
          followerCount: count is num ? count.toInt() : null,
        );
      }
    }
    final actualFollow = result?.followedByMe ?? follow;
    final ids = await FollowedIdsStore.load(_userId);
    await FollowedIdsStore.save(_userId, [
      if (actualFollow) designerId,
      for (final id in ids)
        if (id != designerId) id,
    ]);
    return result;
  }

  /// `GET /api/profile/following` → `{ stores: [...] }` (or a list);
  /// `null` while the server has no such route.
  Future<List<FollowedDesigner>?> _serverList() async {
    try {
      final json = await _api.get('/api/profile/following');
      final list = switch (json) {
        final List l => [
          for (final e in l)
            if (e is Map<String, dynamic>) ApiMap(e),
        ],
        final Map<String, dynamic> m => ApiMap(
          m,
        ).unwrap('data').list(['stores', 'following', 'designers', 'items']),
        _ => const <ApiMap>[],
      };
      return [for (final s in list) ?storeOf(s)];
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  /// A remembered store, if the server still says it is followed. Kept when
  /// the check itself fails (offline), dropped when the store is gone.
  Future<FollowedDesigner?> _storeIfFollowed(String id) async {
    try {
      final social = await _api.get('/api/stores/$id/social');
      if (social is Map<String, dynamic> &&
          ApiMap(social).any(['followedByMe']) == false) {
        return null;
      }
    } on ApiException catch (e) {
      if (e.status == 404) return null;
    } catch (_) {}
    try {
      final json = await _api.get('/api/stores/$id');
      final s = ApiMap(json as Map<String, dynamic>).unwrap('store');
      return storeOf(s, fallbackId: id) ??
          FollowedDesigner(id: id, handle: '', avatarUrl: null);
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      return FollowedDesigner(id: id, handle: '', avatarUrl: null);
    } catch (_) {
      return FollowedDesigner(id: id, handle: '', avatarUrl: null);
    }
  }

  /// A store row (`/api/stores/{id}` or a following list) → the card
  /// (public for tests); `null` without an id.
  static FollowedDesigner? storeOf(ApiMap s, {String? fallbackId}) {
    final id = s.str(['designerId', 'id'], fallbackId ?? '');
    if (id.isEmpty) return null;
    final person = s.unwrap('personalInfo');
    final display = person.str(['displayName']).isNotEmpty
        ? person.str(['displayName'])
        : s.str(['displayName']);
    final name = s.str(['businessName', 'storeName', 'name']);
    return FollowedDesigner(
      id: id,
      name: name.isNotEmpty ? name : display,
      handle: ApiStorePosts.handleOf(display.isNotEmpty ? display : name),
      avatarUrl: s.strOrNull(['profilePhotoUrl', 'photoUrl', 'avatarUrl']),
      category: s.str(['category']),
    );
  }
}

/// The store ids a customer followed on this phone, newest first, per
/// account. Only used until the server lists them
/// (`GET /api/profile/following`). Storage errors are ignored.
abstract final class FollowedIdsStore {
  static String _key(String userId) => 'following.$userId';

  /// Set in tests (no plugin) to keep the ids in memory.
  static Map<String, List<String>>? memory;

  static Future<List<String>> load(String? userId) async {
    if (userId == null || userId.isEmpty) return const [];
    if (memory case final m?) return [...?m[_key(userId)]];
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_key(userId)) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  static Future<void> save(String? userId, List<String> ids) async {
    if (userId == null || userId.isEmpty) return;
    if (memory case final m?) {
      m[_key(userId)] = [...ids];
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key(userId), ids);
    } catch (_) {}
  }
}
