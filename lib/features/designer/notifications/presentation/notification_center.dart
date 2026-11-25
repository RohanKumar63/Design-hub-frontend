import 'package:flutter/foundation.dart';

import '../../../../core/config/app_features.dart';
import '../domain/designer_notification.dart';

/// App-wide notification state for the designer side: the bell badge on
/// every designer page and the Notifications page read the same list, so
/// reading one updates the badge everywhere.
class NotificationCenter extends ChangeNotifier {
  NotificationCenter(this._repository);

  final DesignerNotificationRepository _repository;

  List<DesignerNotification> _items = const [];
  bool _loaded = false;
  bool _loading = false;
  Object? _error;

  /// Booking notifications only while booking is switched on.
  List<DesignerNotification> get items => AppFeatures.instance.booking
      ? _items
      : [
          for (final n in _items)
            if (!NotificationFilter.bookings.matches(n.type)) n,
        ];
  bool get isLoaded => _loaded;
  bool get isLoading => _loading;
  Object? get error => _error;
  int get unreadCount => items.where((n) => !n.read).length;

  /// Loads once (safe to call from build; notifies after the load).
  Future<void> ensureLoaded() =>
      _loaded || _loading ? Future.value() : refresh();

  Future<void> refresh() async {
    _loading = true;
    _error = null;
    try {
      _items = await _repository.loadNotifications();
      _loaded = true;
    } catch (e) {
      _error = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Optimistic; put back if the server refuses.
  Future<void> markRead(String id) async {
    final before = _items;
    _items = [for (final n in _items) n.id == id ? n.markedRead() : n];
    notifyListeners();
    try {
      await _repository.markRead(id);
    } catch (_) {
      _items = before;
      notifyListeners();
    }
  }

  /// Returns false (and restores) when the server refuses.
  Future<bool> markAllRead() async {
    final before = _items;
    _items = [for (final n in _items) n.markedRead()];
    notifyListeners();
    try {
      await _repository.markAllRead();
      return true;
    } catch (_) {
      _items = before;
      notifyListeners();
      return false;
    }
  }
}
