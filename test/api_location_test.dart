import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flaunze/core/location/device_location.dart';
import 'package:flaunze/core/network/api_client.dart';
import 'package:flaunze/core/session/session.dart';
import 'package:flaunze/core/session/session_store.dart';
import 'package:flaunze/core/session/user_role.dart';
import 'package:flaunze/features/designer/store_location/data/api_store_location_repository.dart';
import 'package:flaunze/features/designer/store_location/data/mock_store_location_repository.dart';
import 'package:flaunze/features/designer/store_location/domain/store_location.dart';
import 'package:flaunze/features/designer/store_setup/data/api_designer_store.dart';
import 'package:flaunze/features/user/account/data/api_user_account_repository.dart';
import 'package:flaunze/features/user/account/data/mock_user_account_repository.dart';
import 'package:flaunze/features/user/discovery/data/api_discovery_repository.dart';
import 'package:flaunze/features/user/discovery/domain/discovery_models.dart';

/// Every request the fake server saw, and a server answering [routes]
/// (`'METHOD /path'` → JSON); anything else is 404.
class _Server {
  _Server(this.routes);

  final Map<String, Object?> routes;
  final List<http.Request> seen = [];

  ApiClient get client => ApiClient(
    baseUrl: 'https://api.test',
    client: MockClient((r) async {
      seen.add(r);
      final key = '${r.method} ${r.url.path}';
      final found = routes.containsKey(key);
      return http.Response(
        jsonEncode(found ? routes[key] : {'message': 'Route not found'}),
        found ? 200 : 404,
        headers: {'content-type': 'application/json'},
      );
    }),
  );

  List<Map<String, dynamic>> bodies(String method, String path) => [
    for (final r in seen)
      if (r.method == method && r.url.path == path)
        jsonDecode(r.body) as Map<String, dynamic>,
  ];
}

void _signIn(UserRole role, {double? lat, double? lng}) => Session.signIn(
  SignedInUser(
    id: 'loc-${role.name}',
    role: role,
    fullName: 'Jane Doe',
    email: 'jane@x.test',
    city: '',
    latitude: lat,
    longitude: lng,
  ),
  tokens: const AuthTokens(accessToken: 't', refreshToken: 'r'),
);

void main() {
  setUp(() {
    MockUserAccountRepository.reset();
    MockStoreLocationRepository.reset();
    DeviceLocation.instance = const FakeDeviceLocation();
  });
  tearDown(Session.signOut);

  group('customer location', () {
    const profile = {
      'profile': {
        'gender': 'FEMALE',
        'location': 'Mumbai',
        'interests': ['BRIDAL_WEAR'],
      },
    };

    test('live location goes to /api/me/location with coordinates', () async {
      _signIn(UserRole.user);
      final server = _Server({
        'PUT /api/me/location': {'ok': true},
        'GET /api/profile': profile,
        'PUT /api/profile': profile,
      });
      final repo = ApiUserAccountRepository(server.client);
      await repo.useCurrentLocation();
      final sent = server.bodies('PUT', '/api/me/location').single;
      expect(sent['mode'], 'live');
      expect(sent['latitude'], closeTo(12.9719, 1e-6));
      expect(sent['longitude'], closeTo(77.6412, 1e-6));
      expect(sent['city'], 'Bangalore');
      // The city also lands on the profile, keeping gender and interests.
      expect(server.bodies('PUT', '/api/profile').single, {
        'gender': 'FEMALE',
        'location': 'Bangalore',
        'interests': ['BRIDAL_WEAR'],
      });
    });

    test('a chosen city is sent in city mode, without coordinates', () async {
      _signIn(UserRole.user);
      final server = _Server({
        'PUT /api/me/location': {'ok': true},
        'GET /api/profile': profile,
        'PUT /api/profile': profile,
      });
      await ApiUserAccountRepository(server.client).browseCity('pune');
      expect(server.bodies('PUT', '/api/me/location').single, {
        'mode': 'city',
        'city': 'Pune',
      });
    });

    test('no /api/me/location yet: the city still reaches the profile, '
        'and the missing route is not asked again', () async {
      _signIn(UserRole.user);
      final server = _Server({
        'GET /api/profile': profile,
        'PUT /api/profile': profile,
      });
      final repo = ApiUserAccountRepository(server.client);
      await repo.browseCity('Delhi');
      await repo.browseCity('Jaipur');
      expect(
        server.seen.where((r) => r.url.path == '/api/me/location'),
        hasLength(1),
      );
      expect(server.bodies('PUT', '/api/profile').map((b) => b['location']), [
        'Delhi',
        'Jaipur',
      ]);
    });

    test('after a restart the saved city comes back from the server', () async {
      _signIn(UserRole.user);
      final server = _Server({
        'GET /api/me/location': {'mode': 'city', 'city': 'Chennai'},
      });
      final prefs = await ApiUserAccountRepository(server.client)
          .loadLocation();
      expect(prefs.current.isSet, isTrue);
      expect(prefs.current.enabled, isFalse);
      expect(prefs.current.city, 'Chennai');
      expect(Session.city, 'Chennai');
    });

    test('after a restart a saved live location restores coordinates and address', () async {
      _signIn(UserRole.user);
      final server = _Server({
        'GET /api/me/location': {
          'mode': 'live',
          'city': 'Noida',
          'latitude': 28.5355,
          'longitude': 77.3910,
          'address': 'Sector 62, Noida',
        },
      });
      final prefs = await ApiUserAccountRepository(server.client)
          .loadLocation();
      expect(prefs.current.isSet, isTrue);
      expect(prefs.current.enabled, isTrue);
      expect(prefs.current.city, 'Noida');
      expect(prefs.current.address, 'Sector 62, Noida');
      expect(Session.city, 'Noida');
      expect(Session.user?.latitude, closeTo(28.5355, 1e-6));
      expect(Session.user?.longitude, closeTo(77.3910, 1e-6));
    });

    test('null location on /api/me/location falls back to /api/profile', () async {
      _signIn(UserRole.user);
      final server = _Server({
        'GET /api/me/location': {'mode': null, 'city': null},
        'GET /api/profile': profile,
      });
      final prefs = await ApiUserAccountRepository(server.client)
          .loadLocation();
      expect(prefs.current.city, 'Mumbai');
      expect(prefs.current.enabled, isFalse);
    });

    test('cities come only from /api/cities (no built-in list)', () async {
      _signIn(UserRole.user);
      final withRoute = _Server({
        'GET /api/cities': {
          'cities': [
            {'name': 'Surat'},
            'Indore',
            'surat',
          ],
        },
      });
      expect(await ApiUserAccountRepository(withRoute.client).loadCities(), [
        'Surat',
        'Indore',
      ]);
      final empty = _Server({
        'GET /api/cities': <String, Object?>{'cities': []},
      });
      expect(
        await ApiUserAccountRepository(empty.client).loadCities(),
        isEmpty,
      );
      final without = _Server({});
      await expectLater(
        ApiUserAccountRepository(without.client).loadCities(),
        throwsA(anything),
      );
    });
  });

  group('discovery', () {
    test('Home sends lat/lng on live location', () async {
      _signIn(UserRole.user, lat: 12.5, lng: 77.25);
      final server = _Server({'GET /api/home': <String, Object?>{}});
      await ApiDiscoveryRepository(server.client).loadHomeFeed(city: 'Pune');
      // (`/api/home-slides` is also asked when Home has no slides.)
      final q = server.seen
          .singleWhere((r) => r.url.path == '/api/home')
          .url
          .queryParameters;
      expect(q['city'], 'Pune');
      expect(q['lat'], '12.500000');
      expect(q['lng'], '77.250000');
    });

    test('a chosen city sends no coordinates', () async {
      _signIn(UserRole.user);
      final server = _Server({'GET /api/home': <String, Object?>{}});
      await ApiDiscoveryRepository(server.client).loadHomeFeed(city: 'Pune');
      expect(
        server.seen
            .singleWhere((r) => r.url.path == '/api/home')
            .url
            .queryParameters
            .keys,
        ['city'],
      );
    });

    test('search asks /api/designers with the filters', () async {
      _signIn(UserRole.user, lat: 19.0, lng: 72.8);
      final server = _Server({
        'GET /api/designers': {
          'designers': [
            {'id': 'd1', 'name': 'Aarna', 'distanceKm': 2.4},
          ],
        },
      });
      final results = await ApiDiscoveryRepository(server.client)
          .searchDesigners(
            query: ' bridal ',
            city: 'Mumbai',
            sort: DesignerSort.rating,
            filters: const DesignerFilters(
              maxDistanceKm: 10,
              categoryIds: {'bridal', 'saree'},
              maxBudget: 5000,
              availableOnly: true,
            ),
          );
      expect(results.single.name, 'Aarna');
      expect(results.single.distanceKm, 2.4);
      final q = server.seen.single.url.queryParameters;
      expect(q, {
        'q': 'bridal',
        'city': 'Mumbai',
        'lat': '19.000000',
        'lng': '72.800000',
        'sort': 'rating',
        'maxDistanceKm': '10',
        'categories': 'bridal,saree',
        'maxBudget': '5000',
        'availableOnly': 'true',
      });
    });

    test('no search route yet: the fallback answers', () async {
      _signIn(UserRole.user);
      final server = _Server({});
      final results = await ApiDiscoveryRepository(server.client)
          .searchDesigners(query: 'x', city: 'Pune');
      expect(results, isEmpty);
    });
  });

  group('designer store location', () {
    const pinned = StoreLocation(
      storeName: 'Aarna Couture',
      addressLine: '12th Main Road',
      area: 'Indiranagar',
      city: 'Bangalore',
      pincode: '560038',
      latitude: 12.97,
      longitude: 77.64,
    );

    test('save sends the address and the pin', () async {
      _signIn(UserRole.designer);
      final server = _Server({
        'PUT /api/designer/store/location': {'ok': true},
      });
      final repo = ApiStoreLocationRepository(ApiDesignerStore(server.client));
      final saved = await repo.save(pinned);
      expect(saved.latitude, 12.97);
      expect(server.bodies('PUT', '/api/designer/store/location').single, {
        'addressLine': '12th Main Road',
        'landmark': '',
        'area': 'Indiranagar',
        'city': 'Bangalore',
        'pincode': '560038',
        'latitude': 12.97,
        'longitude': 77.64,
      });
    });

    test('a bad form is refused before anything is sent', () async {
      _signIn(UserRole.designer);
      final server = _Server({});
      final repo = ApiStoreLocationRepository(ApiDesignerStore(server.client));
      await expectLater(
        repo.save(
          const StoreLocation(
            storeName: '',
            addressLine: '',
            area: '',
            city: '',
          ),
        ),
        throwsA(isA<StoreLocationException>()),
      );
      expect(server.seen, isEmpty);
    });

    test('load reads the server pin', () async {
      _signIn(UserRole.designer);
      final server = _Server({
        'GET /api/designer/store/location': {
          'location': {
            'addressLine': '5 MG Road',
            'area': 'Ashok Nagar',
            'city': 'Bangalore',
            'pincode': '560001',
            'latitude': 12.975,
            'longitude': 77.606,
          },
        },
        'GET /api/designer/store': {
          'store': {
            'basicInfo': {'businessName': 'Aarna Couture'},
          },
        },
      });
      final l = await ApiStoreLocationRepository(
        ApiDesignerStore(server.client),
      ).load();
      expect(l.storeName, 'Aarna Couture');
      expect(l.addressLine, '5 MG Road');
      expect(l.hasPin, isTrue);
      expect(l.longitude, 77.606);
    });

    test('no route yet: the form starts from the store address and a save '
        'is kept on the phone', () async {
      _signIn(UserRole.designer);
      final server = _Server({
        'GET /api/designer/store': {
          'store': {
            'basicInfo': {
              'businessName': 'Aarna Couture',
              'studioAddress': '22 Brigade Road',
              'city': 'Bangalore',
            },
          },
        },
      });
      final repo = ApiStoreLocationRepository(ApiDesignerStore(server.client));
      final first = await repo.load();
      expect(first.addressLine, '22 Brigade Road');
      expect(first.city, 'Bangalore');
      expect(first.hasPin, isFalse);

      await repo.save(pinned);
      final again = await repo.load();
      expect(again.hasPin, isTrue);
      expect(again.addressLine, '12th Main Road');
    });
  });
}
