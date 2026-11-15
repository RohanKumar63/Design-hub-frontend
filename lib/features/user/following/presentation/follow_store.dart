import 'package:flutter/foundation.dart';

import '../../feed/domain/feed_models.dart';
import '../domain/follow_repository.dart';

/// The one app-wide answer to "do I follow this designer?".
///
/// Every screen reads and changes follows through this store, so following
/// someone on their store page updates the Feed's "Designers You Follow" at
/// once. Changes are optimistic: the UI flips immediately and is rolled back
/// if the server call fails.
class FollowStore extends ChangeNotifier {
  FollowStore(this._repository);

  final FollowRepository _repository;

  Set<String> _ids = {};
  final Set<String> _pending = {};
  bool _loaded = false;
  Future<void>? _loading;

  bool get isLoaded => _loaded;

  /// Ids in follow order is not guaranteed; treat as a set.
  Set<String> get followingIds => Set.unmodifiable(_ids);

  bool isFollowing(String designerId) => _ids.contains(designerId);

  /// True while a follow / unfollow for [designerId] is in flight.
  bool isBusy(String designerId) => _pending.contains(designerId);

  /// The followed stores (name, photo, category), newest follow first.
  /// Also refreshes [followingIds] so every Follow button agrees.
  Future<List<FollowedDesigner>> loadStores() async {
    final stores = await _repository.loadFollowedStores();
    final ids = {for (final s in stores) s.id};
    if (_pending.isEmpty && (!_loaded || !_sameIds(ids))) {
      _ids = ids;
      _loaded = true;
      notifyListeners();
    }
    return stores;
  }

  bool _sameIds(Set<String> other) =>
      other.length == _ids.length && other.containsAll(_ids);

  /// Loads once; later calls reuse the first request. [force] reloads.
  Future<void> ensureLoaded({bool force = false}) {
    if (_loaded && !force) return Future.value();
    return _loading ??= () async {
      try {
        _ids = await _repository.loadFollowing();
        _loaded = true;
        notifyListeners();
      } finally {
        _loading = null;
      }
    }();
  }

  /// Flips the follow state. Returns false (and restores the old state) when
  /// the server refuses, so the caller can show a message.
  Future<bool> toggle(String designerId) async {
    if (_pending.contains(designerId)) return true;
    final follow = !_ids.contains(designerId);
    _pending.add(designerId);
    _apply(designerId, follow);
    try {
      await _repository.setFollowing(designerId, follow: follow);
      return true;
    } catch (_) {
      _apply(designerId, !follow);
      return false;
    } finally {
      _pending.remove(designerId);
      notifyListeners();
    }
  }

  void _apply(String id, bool follow) {
    _ids = {..._ids};
    follow ? _ids.add(id) : _ids.remove(id);
    notifyListeners();
  }
}
