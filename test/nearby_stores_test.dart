import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/user/discovery/data/api_discovery_repository.dart';
import 'package:design_hub/features/user/discovery/domain/discovery_models.dart';

/// The real answer of `GET /api/stores/nearby` (2026-11-14, Gorakhpur).
Map<String, Object?> _nearby({double km = 0, String text = 'At location'}) => {
  'success': true,
  'radiusKm': 15,
  'stores': [
    {
      'designerId': 19,
      'businessName': 'test',
      'category': 'Bridal Wear',
      'address': 'Gorakhpur',
      'location': 'Surajkund Colony, Gorakhpur, Uttar Pradesh 273015, India',
      'latitude': 26.7680442,
      'longitude': 83.3458323,
      'distanceKm': km,
      'distanceText': text,
      'profilePhotoUrl': null,
      'profileBannerUrl': '/api/stores/19/banner',
      'tagline': 'Bespoke bridal couture',
    },
  ],
};

void main() {
  final calls = <Uri>[];

  ApiDiscoveryRepository repo() => ApiDiscoveryRepository(
    ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient((r) async {
        calls.add(r.url);
        final found = r.url.path == '/api/stores/nearby';
        return http.Response(
          jsonEncode(found ? _nearby() : {'message': 'Route not found'}),
          found ? 200 : 404,
          headers: {'content-type': 'application/json'},
        );
      }),
    ),
  );

  void customerAt({double? lat, double? lng, String city = 'Gorakhpur'}) {
    Session.signIn(
      SignedInUser(
        id: 'u1',
        role: UserRole.user,
        fullName: 'Gautam',
        email: 'gautam@gmail.com',
        city: city,
        latitude: lat,
        longitude: lng,
      ),
    );
  }

  setUp(calls.clear);
  tearDown(Session.signOut);

  test('reads the nearby stores: name, place, distance badge, pictures', () {
    final s = ApiDiscoveryRepository.nearbyFromJson(
      _nearby(km: 0.8, text: '800 m away'),
    ).single;
    expect(s.id, '19');
    expect(s.name, 'test');
    expect(s.category, 'Bridal Wear');
    expect(s.city, startsWith('Surajkund Colony'));
    expect(s.distanceKm, 0.8);
    expect(s.distanceText, '800 m away');
    expect(s.imageUrl, '/api/stores/19/banner');
    expect(s.logoUrl, isNull);
    expect(s.latitude, closeTo(26.768, 0.001));
    // The server says nothing about verification: no Verified badge.
    expect(s.isVerified, isFalse);
    expect(s.reviewCount, 0);
  });

  test('live location: asks with the phone position and the radius', () async {
    customerAt(lat: 26.768, lng: 83.3458);
    final stores = await repo().loadNearby(city: 'Gorakhpur', radiusKm: 5);
    expect(stores.single.distanceText, 'At location');
    final q = calls.single.queryParameters;
    expect(calls.single.path, '/api/stores/nearby');
    expect(q['latitude'], '26.768000');
    expect(q['longitude'], '83.345800');
    expect(q['radiusKm'], '5');
  });

  test('a chosen city (no GPS): measured from the city centre', () async {
    customerAt(city: 'Gorakhpur');
    await repo().loadNearby(city: 'Gorakhpur', radiusKm: 10);
    // The test geocoder places every city at its fixed pin.
    expect(calls.single.queryParameters['latitude'], '12.971900');
    expect(calls.single.queryParameters['radiusKm'], '10');
  });

  test('Home: Designers Near You comes from the nearby route (15 km)', () async {
    customerAt(lat: 26.768, lng: 83.3458);
    final feed = await repo().loadHomeFeed(city: 'Gorakhpur');
    expect(feed.nearbyDesigners.single.name, 'test');
    final nearby = calls.firstWhere((u) => u.path == '/api/stores/nearby');
    expect(nearby.queryParameters['radiusKm'], '15');
  });

  test('search uses the nearby route while /api/designers is missing', () async {
    customerAt(lat: 26.768, lng: 83.3458);
    final found = await repo().searchDesigners(
      query: 'bridal',
      city: 'Gorakhpur',
      filters: const DesignerFilters(maxDistanceKm: 10),
    );
    expect(found.single.id, '19');
    final nearby = calls.lastWhere((u) => u.path == '/api/stores/nearby');
    expect(nearby.queryParameters['search'], 'bridal');
    expect(nearby.queryParameters['radiusKm'], '10');
  });

  test('the Filters sheet offers the server radii: 5, 10, 15 km', () async {
    final options = await repo().loadFilterOptions();
    expect(options.distancesKm, [5, 10, 15]);
  });

  testWidgets('no position at all: empty, no request', (tester) async {
    customerAt(city: '');
    expect(await repo().loadNearby(city: '', radiusKm: 15), isEmpty);
    expect(calls, isEmpty);
  });
}
