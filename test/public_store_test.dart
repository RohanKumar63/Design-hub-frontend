import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/designer/content/data/api_content_repository.dart';
import 'package:design_hub/features/designer/portfolio/data/api_designer_portfolio_repository.dart';
import 'package:design_hub/features/designer/profile/data/api_designer_profile_repository.dart';
import 'package:design_hub/features/designer/services/data/api_designer_service_repository.dart';
import 'package:design_hub/features/designer/store_setup/data/api_designer_store.dart';
import 'package:design_hub/features/user/designer_profile/data/api_designer_repository.dart';
import 'package:design_hub/features/user/designer_profile/domain/designer_profile.dart';
import 'package:design_hub/features/user/designer_profile/domain/designer_repository.dart';
import 'package:design_hub/features/user/portfolio/data/api_portfolio_repository.dart';

/// The real public answers for store 7 (2026-11-14), seen by a customer.
const _store = {
  'success': true,
  'store': {
    'designerId': 7,
    'businessName': 'test',
    'category': 'Bridal Wear',
    'address': 'noida',
    'location': 'Noida, Uttar Pradesh, India',
    'latitude': null,
    'longitude': null,
    'profilePhotoUrl': '/api/stores/7/photo',
    'profileBannerUrl': '/api/stores/7/banner',
    'tagline': 'test',
    'yearsOfExperience': 1,
    'studioAddress': 'noida',
    'personalInfo': {
      'displayName': 'Rk collection',
      'profession': 'Fashion Designer',
      'bio': 'Bridal couture from Noida.',
      'website': 'https://rk.example',
      'instagramUrl': null,
      'facebookUrl': '',
      'pinterestUrl': 'https://pinterest.example/rk',
      'otherUrl': null,
    },
  },
};

const _posts = {
  'designer': {'designerId': 7, 'followerCount': 3, 'followedByMe': false},
  'posts': [
    {
      'id': 5,
      'caption': 'Reel one',
      'createdAt': '2026-11-13T23:41:55.815Z',
      'videos': [
        {'videoId': 'v.mp4', 'url': '/api/stores/7/posts/5/videos/v.mp4'},
      ],
      'images': [],
    },
    {
      'id': 4,
      'caption': 'Picture',
      'createdAt': '2026-11-13T22:55:00.367Z',
      'videos': [],
      'images': [
        {'imageId': 'p.webp', 'url': '/api/stores/7/posts/4/images/p.webp'},
      ],
    },
  ],
};

ApiClient _api(Map<String, Object> routes) => ApiClient(
  baseUrl: 'https://api.test',
  client: MockClient((r) async {
    final body = routes[r.url.path];
    return http.Response(
      jsonEncode(body ?? {'message': 'Route not found'}),
      body == null ? 404 : 200,
      headers: {'content-type': 'application/json'},
    );
  }),
);

ApiDesignerRepository _repo(Map<String, Object> routes) {
  final api = _api(routes);
  final store = ApiDesignerStore(api);
  return ApiDesignerRepository(
    store: store,
    profile: ApiDesignerProfileRepository(api),
    services: ApiDesignerServiceRepository(store),
    portfolio: ApiDesignerPortfolioRepository(store),
    content: ApiContentRepository(store),
  );
}

void main() {
  setUp(
    () => Session.signIn(
      const SignedInUser(
        id: 'u1',
        role: UserRole.user,
        fullName: 'Gautam',
        email: 'gautam@gmail.com',
        city: 'Noida',
      ),
    ),
  );
  tearDown(Session.signOut);

  final full = {
    '/api/stores/7': _store,
    '/api/stores/7/posts': _posts,
    '/api/stores/7/social': {'designerId': 7, 'followerCount': 3},
  };

  test('a customer sees the banner, bio and links the server sends', () async {
    final p = await _repo(full).loadProfile('7');
    expect(p.name, 'test');
    expect(p.tagline, 'test');
    expect(p.bannerUrl, '/api/stores/7/banner');
    expect(p.logoUrl, '/api/stores/7/photo');
    expect(p.bio, 'Bridal couture from Noida.');
    expect(p.area, 'noida');
    expect(
      [for (final l in p.socialLinks) (l.network, l.url)],
      [
        (SocialNetworkKind.pinterest, 'https://pinterest.example/rk'),
        (SocialNetworkKind.website, 'https://rk.example'),
      ],
    );
  });

  test('About the Designer comes from personalInfo', () async {
    final o = (await _repo(full).loadProfile('7')).owner!;
    expect(o.name, 'Rk collection');
    expect(o.role, 'Fashion Designer');
    expect(o.about, 'Bridal couture from Noida.');
    expect(o.experienceYears, 1);
    expect(o.photoUrl, '/api/stores/7/photo');
    expect(o.specializations, ['Bridal Wear']);
  });

  test('reels, post count and followers come from the public routes', () async {
    final p = await _repo(full).loadProfile('7');
    expect(p.reels.single.id, '5');
    expect(p.reels.single.title, 'Reel one');
    expect(p.postCount, 1); // picture posts only
    expect(p.followerCount, 3);
  });

  test('posts or followers failing still shows the store', () async {
    final p = await _repo({'/api/stores/7': _store}).loadProfile('7');
    expect(p.name, 'test');
    expect(p.reels, isEmpty);
    expect(p.postCount, 0);
    expect(p.followerCount, 0);
  });

  test('New Arrivals and Collection show once the server sends them', () async {
    final withLists = {
      ...full,
      '/api/stores/7': {
        'store': {
          ...(_store['store']! as Map<String, Object?>),
          'services': [
            {
              'id': 4,
              'title': 'Lehenga',
              'price': '5000',
              'deliveryTime': '20 days',
              'images': [
                {'url': '/api/stores/7/services/a.webp'},
              ],
            },
          ],
          'portfolio': [
            {
              'id': 2,
              'category': 'Saree',
              'images': [
                {'url': '/api/stores/7/portfolio/a.webp'},
                {'url': '/api/stores/7/portfolio/b.webp'},
              ],
            },
          ],
        },
      },
    };
    final p = await _repo(withLists).loadProfile('7');
    expect(p.services.single.title, 'Lehenga');
    expect(p.services.single.turnaroundDays, 20);
    expect(p.portfolio.single.title, 'Saree');
    expect(p.portfolio.single.photoCount, 2);
  });

  test('an unknown store is still "not found"', () async {
    expect(
      _repo(full).loadProfile('99'),
      throwsA(isA<DesignerNotFoundException>()),
    );
  });

  // The separate customer routes (when the store answer has no lists).
  final separate = {
    ...full,
    '/api/stores/7/services': {
      'services': [
        {
          'id': 4,
          'title': 'test',
          'description': 'tagsg',
          'price': '5000',
          'deliveryTime': '20 days',
          'images': [
            {'id': 11, 'imageId': 'a.webp'},
            {'id': 12, 'imageId': 'b.webp', 'url': '/cdn/b.webp'},
          ],
        },
      ],
    },
    '/api/stores/7/portfolio': [
      {
        'id': 4,
        'category': 'Saree',
        'images': [
          {'imageId': 's1.webp'},
          {'imageId': 's2.webp'},
        ],
      },
      {'id': 5, 'category': 'Empty', 'images': []},
    ],
  };

  test('New Arrivals from GET /api/stores/{id}/services', () async {
    final s = (await _repo(separate).loadProfile('7')).services.single;
    expect(s.title, 'test');
    expect(s.price, 5000);
    expect(s.turnaroundDays, 20);
    // No url: the customer image route for its id.
    expect(s.photoUrls, [
      '/api/stores/7/services/images/a.webp',
      '/cdn/b.webp',
    ]);
    expect(s.imageUrl, '/api/stores/7/services/images/a.webp');
  });

  test('Collection from GET /api/stores/{id}/portfolio', () async {
    final p = (await _repo(separate).loadProfile('7')).portfolio;
    expect(p.single.title, 'Saree'); // empty categories are hidden
    expect(p.single.photoCount, 2);
    expect(p.single.imageUrl, '/api/stores/7/portfolio/images/s1.webp');
  });

  test('a Collection category opens with all its photos', () async {
    final api = _api(separate);
    final repo = ApiPortfolioRepository(
      api,
      ApiDesignerPortfolioRepository(ApiDesignerStore(api)),
    );
    final c = await repo.loadCollection('7', '4');
    expect(c.title, 'Saree');
    expect(c.photoUrls, [
      '/api/stores/7/portfolio/images/s1.webp',
      '/api/stores/7/portfolio/images/s2.webp',
    ]);
  });

  test('New Arrivals list (service detail) for another store', () async {
    final list = await _repo(separate).loadServices('7');
    expect(list.single.id, '4');
  });

  test('distance: from the customer to the studio pin (none sent)', () async {
    Session.signIn(
      const SignedInUser(
        id: 'u1',
        role: UserRole.user,
        fullName: 'Gautam',
        email: 'gautam@gmail.com',
        city: 'Gorakhpur',
        latitude: 26.7500,
        longitude: 83.3700,
      ),
    );
    final pinned = {
      ...full,
      '/api/stores/7': {
        'store': {
          ...(_store['store']! as Map<String, Object?>),
          'latitude': 26.7680442,
          'longitude': 83.3458323,
        },
      },
    };
    final p = await _repo(pinned).loadProfile('7');
    expect(p.distanceKm, closeTo(3.1, 0.2));
    expect(p.driveMinutes, 0); // unknown: the footer shows distance only
  });

  test('no studio pin: no distance (never "0.0 km")', () async {
    final p = await _repo(full).loadProfile('7');
    expect(p.distanceKm, 0);
  });

  test(
    'the backend contract: portfolioCategories, publicUrl, ?category=',
    () async {
      final p = await _repo({
        ...full,
        '/api/stores/7': {
          'success': true,
          'store': {
            ...(_store['store']! as Map<String, Object?>),
            'services': [
              {
                'id': 101,
                'title': 'Bespoke Bridal Lehenga',
                'price': '45000.00',
                'deliveryTime': '3-4 weeks',
                'position': 0,
                'images': [
                  {
                    'id': 1,
                    'imageId': 'x.webp',
                    'url': '/api/stores/7/services/images/x.webp',
                    'position': 0,
                  },
                ],
              },
            ],
            'portfolioCategories': [
              {
                'id': 201,
                'category': 'Royal Velvet Collection',
                'images': [
                  {
                    'id': 10,
                    'imageId': 'v.webp',
                    'publicUrl': '/api/stores/7/portfolio/images/v.webp?category=Royal%20Velvet%20Collection',
                  },
                ],
              },
            ],
          },
        },
      }).loadProfile('7');
      expect(p.services.single.price, 45000);
      expect(p.services.single.turnaroundDays, 3);
      expect(
        p.services.single.imageUrl,
        '/api/stores/7/services/images/x.webp',
      );
      expect(p.portfolio.single.title, 'Royal Velvet Collection');
      expect(p.portfolio.single.imageUrl, contains('?category=Royal'));
    },
  );
}
