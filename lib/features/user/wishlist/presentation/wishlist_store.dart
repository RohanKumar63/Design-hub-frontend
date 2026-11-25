import 'package:flutter/foundation.dart';

import '../domain/wishlist_repository.dart';

/// The one app-wide answer to "is this designer in my wishlist?".
///
/// Every heart (Home cards, Stores list, search results, store page) reads
/// and changes it here, so saving on one screen shows everywhere at once and
/// the Profile count stays right. Optimistic: the heart flips immediately
/// and flips back if the server refuses.
class WishlistStore extends ChangeNotifier {
  WishlistStore(this._repository);

  final WishlistRepository _repository;

  WishlistRepository get repository => _repository;

  Set<String> _ids = {};
  final Set<String> _pending = {};
  bool _loaded = false;
  Future<void>? _loading;

  bool get isLoaded => _loaded;
  int get count => _ids.length;

  bool isSaved(String designerId) => _ids.contains(designerId);

  /// Loads once; later calls reuse the first request. [force] reloads.
  Future<void> ensureLoaded({bool force = false}) {
    if (_loaded && !force) return Future.value();
    return _loading ??= () async {
      try {
        _ids = await _repository.loadSavedIds();
        _loaded = true;
        notifyListeners();
      } finally {
        _loading = null;
      }
    }();
  }

  /// Flips the heart. Returns false (and restores it) when the server
  /// refuses, so the caller can show a message.
  Future<bool> toggle(String designerId) async {
    if (_pending.contains(designerId)) return true;
    final save = !_ids.contains(designerId);
    _pending.add(designerId);
    _apply(designerId, save);
    try {
      await _repository.setSaved(designerId, saved: save);
      return true;
    } catch (_) {
      _apply(designerId, !save);
      return false;
    } finally {
      _pending.remove(designerId);
      notifyListeners();
    }
  }

  void _apply(String id, bool save) {
    _ids = {..._ids};
    save ? _ids.add(id) : _ids.remove(id);
    notifyListeners();
  }
}
