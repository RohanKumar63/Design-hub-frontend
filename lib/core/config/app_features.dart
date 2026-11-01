import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../mock/fake_delay.dart';

/// Features the backend can switch on or off without an app update.
@immutable
class FeatureFlags {
  const FeatureFlags({this.booking = false});

  /// Booking appointments, on both sides: customers' Book Appointment /
  /// Book Now / Book again and Bookings tab; designers' Bookings tab,
  /// availability, calendar and dashboard booking sections. Off for the
  /// first launch.
  final bool booking;

  /// `{ "booking": true }`; unknown or missing keys keep the default (off).
  factory FeatureFlags.fromJson(Map<String, dynamic> json) =>
      FeatureFlags(booking: json['booking'] == true);

  Map<String, dynamic> toJson() => {'booking': booking};

  @override
  bool operator ==(Object other) =>
      other is FeatureFlags && other.booking == booking;

  @override
  int get hashCode => booking.hashCode;
}

/// Where the switches come from: `GET /app/config` →
/// `{ "features": { "booking": false } }` (see BACKEND_GUIDE.md).
abstract interface class AppConfigRepository {
  Future<FeatureFlags> loadFeatures();
}

/// The mock "server". Booking is off, like the first launch; run with
/// `--dart-define=FEATURE_BOOKING=true` to try the app with booking on.
class MockAppConfigRepository implements AppConfigRepository {
  const MockAppConfigRepository({this.simulateError = false});

  final bool simulateError;

  /// What the mock server answers (tests may change it).
  static bool booking = const bool.fromEnvironment('FEATURE_BOOKING');

  @override
  Future<FeatureFlags> loadFeatures() async {
    await fakeDelay(100);
    if (simulateError) throw Exception('Mock error');
    return FeatureFlags(booking: booking);
  }
}

/// The switches the running app uses. Screens, the bottom bars and the
/// router listen to it, so turning a feature on in the backend shows it the
/// next time the app starts or comes back to the foreground, with no
/// update.
///
/// - [restore] (before the first screen): the last answer saved on the
///   phone, so an offline start looks the same as last time.
/// - [refresh] (start-up and every resume): asks the backend and saves the
///   answer. On any error the current values stay.
/// - Never asked yet and offline: everything off (the safe launch state).
class AppFeatures extends ChangeNotifier {
  AppFeatures._();

  static final AppFeatures instance = AppFeatures._();

  static const _prefsKey = 'app_features_v1';

  FeatureFlags _flags = const FeatureFlags();

  FeatureFlags get flags => _flags;
  bool get booking => _flags.booking;

  Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved == null) return;
      final json = jsonDecode(saved);
      if (json is Map<String, dynamic>) _set(FeatureFlags.fromJson(json));
    } catch (_) {
      // Corrupt or unreadable: keep the defaults.
    }
  }

  /// Never throws.
  Future<void> refresh(AppConfigRepository repository) async {
    try {
      final fresh = await repository.loadFeatures().timeout(
        const Duration(seconds: 15),
      );
      _set(fresh);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(fresh.toJson()));
    } catch (_) {
      // Offline or server down: keep what we have.
    }
  }

  /// Tests: set the switches directly.
  @visibleForTesting
  void debugSet(FeatureFlags flags) => _set(flags);

  void _set(FeatureFlags flags) {
    if (flags == _flags) return;
    _flags = flags;
    notifyListeners();
  }
}

/// Rebuilds [builder] when the booking switch changes.
class BookingFeature extends StatelessWidget {
  const BookingFeature({super.key, required this.builder});

  final Widget Function(BuildContext context, bool enabled) builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AppFeatures.instance,
    builder: (context, _) => builder(context, AppFeatures.instance.booking),
  );
}
