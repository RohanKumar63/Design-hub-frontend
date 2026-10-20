import 'package:url_launcher/url_launcher.dart';

/// A place to show or navigate to in Google Maps: the coordinates when the
/// backend has them, else the written address.
class MapPlace {
  const MapPlace({
    required this.name,
    required this.address,
    this.latitude,
    this.longitude,
  });

  final String name;
  final String address;
  final double? latitude;
  final double? longitude;

  bool get hasCoordinates => latitude != null && longitude != null;

  /// What Google Maps searches for: "lat,lng", else "name, address".
  String get query => hasCoordinates
      ? '$latitude,$longitude'
      : [name, address].where((s) => s.trim().isNotEmpty).join(', ');
}

/// Opens Google Maps (the app when installed, else the browser). Behind an
/// interface so screens can be tested without the platform plugin.
abstract interface class MapsLauncher {
  /// Turn-by-turn directions from the phone's position to [to].
  Future<bool> directions(MapPlace to);

  /// [place] as a pin on the map.
  Future<bool> show(MapPlace place);

  /// A Maps search, e.g. "fashion designers in Bangalore".
  Future<bool> search(String query);
}

/// Google Maps URLs (https://developers.google.com/maps/documentation/urls):
/// they open the Google Maps app on Android / iOS and the website elsewhere.
class GoogleMapsLauncher implements MapsLauncher {
  const GoogleMapsLauncher();

  static Uri directionsUri(MapPlace to) => Uri.https(
    'www.google.com',
    '/maps/dir/',
    {'api': '1', 'destination': to.query, 'travelmode': 'driving'},
  );

  static Uri placeUri(MapPlace place) => Uri.https(
    'www.google.com',
    '/maps/search/',
    {'api': '1', 'query': place.query},
  );

  static Uri searchUri(String query) => Uri.https(
    'www.google.com',
    '/maps/search/',
    {'api': '1', 'query': query},
  );

  @override
  Future<bool> directions(MapPlace to) => _open(directionsUri(to));

  @override
  Future<bool> show(MapPlace place) => _open(placeUri(place));

  @override
  Future<bool> search(String query) => _open(searchUri(query));

  Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
