import 'dart:async';
import 'dart:ui';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Why the device position could not be read, in words for the user.
class LocationException implements Exception {
  const LocationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Where the phone is: coordinates plus the place name the OS gives for them.
class DevicePlace {
  const DevicePlace({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.city,
    this.country = '',
  });

  final double latitude;
  final double longitude;

  /// "Area, City, State 560038".
  final String address;

  /// As the OS names it (may be "Bengaluru" where the app says "Bangalore").
  final String city;

  /// "India"; empty when the OS does not say.
  final String country;
}

/// Reads the phone's position. Repositories call this (mock and API alike);
/// screens never do.
///
/// [instance] is the fake until `main()` installs [GeolocatorDeviceLocation],
/// so tests never reach the plugin.
abstract class DeviceLocation {
  const DeviceLocation();

  static DeviceLocation instance = const FakeDeviceLocation();

  /// Asks for permission when needed. Throws [LocationException].
  ///
  /// [openSettings]: when GPS is off or access was refused for good, take
  /// the user to the phone settings. Pass `false` for a background refresh
  /// nobody asked for.
  Future<DevicePlace> current({bool openSettings = true});

  /// Coordinates of a typed place name ("Bandra West, Mumbai"), through the
  /// phone's geocoder (no permission needed). `null` when it cannot be
  /// found. Never throws.
  Future<({double latitude, double longitude})?> coordinatesOf(
    String place,
  ) async => null;
}

/// A fixed place, for tests and previews.
class FakeDeviceLocation extends DeviceLocation {
  const FakeDeviceLocation({
    this.place = const DevicePlace(
      latitude: 12.9719,
      longitude: 77.6412,
      address: 'Indiranagar, Bengaluru, Karnataka 560038',
      city: 'Bengaluru',
      country: 'India',
    ),
    this.error,
  });

  final DevicePlace place;

  /// Set to make [current] fail with this message.
  final String? error;

  @override
  Future<DevicePlace> current({bool openSettings = true}) async {
    if (error != null) throw LocationException(error!);
    return place;
  }

  /// Any non-empty text is found at [place]'s pin.
  @override
  Future<({double latitude, double longitude})?> coordinatesOf(
    String text,
  ) async => text.trim().isEmpty
      ? null
      : (latitude: place.latitude, longitude: place.longitude);
}

/// The real one: GPS through `geolocator`, place name through `geocoding`
/// (Android and iOS).
class GeolocatorDeviceLocation extends DeviceLocation {
  const GeolocatorDeviceLocation();

  @override
  Future<DevicePlace> current({bool openSettings = true}) async {
    try {
      await _ensureAllowed(openSettings);
      final position = await _position();
      return await _place(position);
    } on LocationException {
      rethrow;
    } catch (_) {
      throw const LocationException(
        'Could not get your location. Please try again.',
      );
    }
  }

  Future<void> _ensureAllowed(bool openSettings) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      if (openSettings) await Geolocator.openLocationSettings();
      throw const LocationException(
        'Location is turned off on your phone. Turn it on and try again.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(
        'Allow location access to find designers near you.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      // The system prompt is no longer shown; settings is the only way.
      if (openSettings) await Geolocator.openAppSettings();
      throw const LocationException(
        'Location access is off. Turn it on in your phone settings.',
      );
    }
  }

  @override
  Future<({double latitude, double longitude})?> coordinatesOf(
    String place,
  ) async {
    if (place.trim().isEmpty) return null;
    try {
      final found = await Geocoding().locationFromAddress(
        place.trim(),
        locale: const Locale('en', 'IN'),
      );
      final first = found.firstOrNull;
      return first == null
          ? null
          : (latitude: first.latitude, longitude: first.longitude);
    } catch (_) {
      return null;
    }
  }

  /// City level is enough, so a quick fix beats a precise one.
  Future<Position> _position() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on TimeoutException {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return last;
      throw const LocationException(
        'Finding your location took too long. Please try again.',
      );
    }
  }

  Future<DevicePlace> _place(Position position) async {
    List<Placemark> places;
    try {
      // English names whatever the phone language is.
      places = await Geocoding().placemarkFromCoordinates(
        position.latitude,
        position.longitude,
        locale: const Locale('en', 'IN'),
      );
    } catch (_) {
      places = const [];
    }
    if (places.isEmpty) {
      throw const LocationException(
        'Could not find your address. Check your internet and try again.',
      );
    }
    final p = places.first;
    String? filled(String? value) =>
        value == null || value.trim().isEmpty ? null : value.trim();
    final city =
        filled(p.locality) ??
        filled(p.subAdministrativeArea) ??
        filled(p.administrativeArea) ??
        '';
    final state = [
      filled(p.administrativeArea),
      filled(p.postalCode),
    ].nonNulls.join(' ');
    final parts = <String>[];
    for (final part in [filled(p.subLocality), filled(p.locality), state]) {
      if (part != null && part.isNotEmpty && !parts.contains(part)) {
        parts.add(part);
      }
    }
    return DevicePlace(
      latitude: position.latitude,
      longitude: position.longitude,
      address: parts.join(', '),
      city: city,
      country: filled(p.country) ?? '',
    );
  }
}
