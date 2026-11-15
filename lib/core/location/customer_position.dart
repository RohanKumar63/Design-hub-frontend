import 'dart:math' as math;

import '../session/session.dart';
import 'device_location.dart';

typedef LatLng = ({double latitude, double longitude});

/// Where the customer is, for distances (Home "Designers Near You", search,
/// a store page's distance): their live position when they use it, else
/// the centre of the city they picked (looked up on the phone once per
/// city). `null` = unknown.
class CustomerPosition {
  const CustomerPosition._();

  static final _cityCentres = <String, LatLng?>{};

  static Future<LatLng?> of([String? city]) async {
    final u = Session.user;
    if (u?.latitude != null && u?.longitude != null) {
      return (latitude: u!.latitude!, longitude: u.longitude!);
    }
    final name = (city ?? u?.city ?? '').trim();
    if (name.isEmpty) return null;
    final key = name.toLowerCase();
    if (_cityCentres.containsKey(key)) return _cityCentres[key];
    final found = await DeviceLocation.instance.coordinatesOf('$name, India');
    return _cityCentres[key] = found;
  }

  /// Straight-line distance in km between two pins.
  static double kmBetween(LatLng a, LatLng b) {
    const earthKm = 6371.0;
    double rad(double deg) => deg * math.pi / 180;
    final dLat = rad(b.latitude - a.latitude);
    final dLng = rad(b.longitude - a.longitude);
    final h =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(a.latitude)) *
            math.cos(rad(b.latitude)) *
            math.pow(math.sin(dLng / 2), 2);
    return earthKm * 2 * math.asin(math.min(1, math.sqrt(h)));
  }
}
