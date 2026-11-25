import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Is the phone online? Checked with a quick DNS lookup of the photo CDN:
/// every few seconds while offline, less often while online, and at once
/// when the app comes back to the foreground ([checkNow]).
///
/// [generation] goes up each time the phone comes back online, so
/// `AppImage` retries photos that failed while offline.
///
/// Tests keep the default [NetworkStatus.alwaysOnline] (no lookups, no
/// timers); the app calls [start] in `main()`.
class NetworkStatus extends ChangeNotifier {
  NetworkStatus.alwaysOnline() : _probe = null;

  NetworkStatus({Future<bool> Function()? probe}) : _probe = probe ?? _lookup;

  static NetworkStatus instance = NetworkStatus.alwaysOnline();

  final Future<bool> Function()? _probe;
  Timer? _timer;
  bool _online = true;
  int _generation = 0;
  bool _checking = false;

  bool get isOnline => _online;
  int get generation => _generation;

  static const _offlineEvery = Duration(seconds: 5);
  static const _onlineEvery = Duration(seconds: 30);

  static Future<bool> _lookup() async {
    try {
      final r = await InternetAddress.lookup('images.unsplash.com')
          .timeout(const Duration(seconds: 5));
      return r.isNotEmpty && r.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Starts checking (app only).
  void start() {
    if (_probe == null) return;
    checkNow();
  }

  /// Checks right away (e.g. the app returned to the foreground).
  Future<void> checkNow() async {
    final probe = _probe;
    if (probe == null || _checking) return;
    _checking = true;
    _timer?.cancel();
    try {
      _set(await probe());
    } finally {
      _checking = false;
      _timer = Timer(_online ? _onlineEvery : _offlineEvery, checkNow);
    }
  }

  void _set(bool online) {
    if (online == _online) return;
    if (online) _generation++; // back online: retry failed photos
    _online = online;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
