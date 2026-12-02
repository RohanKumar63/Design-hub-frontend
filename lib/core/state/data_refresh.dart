import 'package:flutter/foundation.dart';

/// Notifies active user tabs (Home, Feed) to silently reload from the server
/// when the app returns to the foreground or the user switches tabs, so
/// designer updates appear without logging out and back in.
class DataRefresh extends ChangeNotifier {
  DataRefresh._();

  static final DataRefresh instance = DataRefresh._();

  int _version = 0;

  /// Incremented on every refresh signal.
  int get version => _version;

  void trigger() {
    _version++;
    notifyListeners();
  }
}
