import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flaunze/app/di/services.dart';
import 'package:flaunze/app/theme/app_theme.dart';
import 'package:flaunze/core/content/api_banner_repository.dart';
import 'package:flaunze/core/network/api_json.dart';
import 'package:flaunze/features/designer/catalog/data/api_designer_catalog_repository.dart';
import 'package:flaunze/features/designer/dashboard/data/api_designer_dashboard_repository.dart';
import 'package:flaunze/features/designer/dashboard/domain/designer_dashboard.dart';
import 'package:flaunze/core/network/api_client.dart';
import 'package:flaunze/core/session/session.dart';
import 'package:flaunze/features/user/discovery/data/api_discovery_repository.dart';
import 'package:flaunze/features/user/discovery/data/mock_discovery_repository.dart';
import 'package:flaunze/features/user/discovery/presentation/screens/user_home_screen.dart';
import 'package:flaunze/features/user/discovery/presentation/widgets/home_cards.dart';

import 'support/test_session.dart';

/// A server with [home] at `/api/home` (`null` = 404, not built yet) and
/// [categories] at `/api/categories` (the admin's list).
ApiDiscoveryRepository _server({
  Map<String, Object?>? home,
  List<Object?> categories = const [],
  int homeStatus = 200,
}) => ApiDiscoveryRepository(
  ApiClient(
    baseUrl: 'https://api.test',
    client: MockClient((r) async {
      final json = switch (r.url.path) {
        '/api/categories' => {'categories': categories},
        '/api/home' when home != null => home,
        _ => {'message': 'Route not found'},
      };
      final status = switch (r.url.path) {
        '/api/categories' => 200,
        '/api/home' when home != null => homeStatus,
        _ => 404,
      };
      return http.Response(
        jsonEncode(json),
        status,
        headers: {'content-type': 'application/json'},
      );
    }),
  ),
);

/// An API client whose server answers only [routes] (path → JSON);
/// everything else is 404 "Route not found".
ApiClient _client(Map<String, Object?> routes) => ApiClient(
  baseUrl: 'https://api.test',
  client: MockClient((r) async {
    final found = routes.containsKey(r.url.path);
    return http.Response(
      jsonEncode(found ? routes[r.url.path] : {'message': 'Route not found'}),
      found ? 200 : 404,
      headers: {'content-type': 'application/json'},
    );
  }),
);

const _adminCategories = [
  {'id': 'c1', 'name': 'Bridal Couture', 'imageUrl': ''},
  {'id': 'c2', 'name': 'Kids Wear', 'imageUrl': ''},
];

Future<void> _pumpHome(WidgetTester tester, ApiDiscoveryRepository repo) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: UserHomeScreen(repository: repo)),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump();
}

void main() {
  setUp(() {
    Services.instance = Services.mock();
    signInFor('/home');
  });

  group('ApiDiscoveryRepository', () {
    test('home slider from /api/home-slides when /api/home has none', () async {
      // The real answer (2026-11-14), plus a hidden slide.
      final repo = ApiDiscoveryRepository(
        _client({
          '/api/home-slides': {
            'slides': [
              {
                'id': 6,
                'eyebrow': 'test',
                'title': 'Saree slide',
                'subtitle': 'test',
                'buttonLabel': 'Shop sarees',
                'buttonOpens': 'Saree',
                'categoryId': 3,
                'imageUrl': 'https://x.test/api/home-slides/images/b.webp',
                'isActive': true,
                'showSlide': true,
                'position': 1,
              },
              {
                'id': 5,
                'eyebrow': 'test',
                'title': 'designer hub',
                'subtitle': 'this is testing 1',
                'buttonLabel': 'Explore Designers',
                'buttonOpens': 'Search (no style)',
                'categoryId': null,
                'imageUrl': 'https://x.test/api/home-slides/images/a.webp',
                'isActive': true,
                'showSlide': true,
                'position': 0,
              },
              {
                'id': 7,
                'title': 'Hidden',
                'imageUrl': 'https://x.test/c.webp',
                'isActive': false,
                'position': 2,
              },
            ],
          },
        }),
      );
      final slides = (await repo.loadHomeFeed(city: 'Noida')).heroSlides;
      expect(slides.map((s) => s.title), ['designer hub', 'Saree slide']);
      expect(slides.first.styleId, isNull);
      expect(slides.last.styleId, '3');
      expect(slides.last.buttonLabel, 'Shop sarees');
    });

    test('Explore by Style reads /api/styles when /api/home returns 404', () async {
      final repo = ApiDiscoveryRepository(
        _client({
          '/api/styles': {
            'categories': [
              {
                'id': '5',
                'label': 'Bridal Wear',
                'name': 'Bridal Wear',
                'searchTag': 'bridal-wear',
                'slug': 'bridal-wear',
                'imageUrl': 'https://x.test/api/styles/images/bridal.webp',
                'iconKey': 'other',
              },
              {
                'id': '6',
                'name': 'Inactive Style',
                'isActive': false,
              },
            ],
          },
        }),
      );
      final feed = await repo.loadHomeFeed(city: 'Bangalore');
      expect(feed.styleCategories.map((c) => c.name), ['Bridal Wear']);
      expect(feed.styleCategories.single.id, '5');
      expect(
        feed.styleCategories.single.imageUrl,
        'https://x.test/api/styles/images/bridal.webp',
      );
      expect(feed.styleCategories.single.tag, 'Bridal Wear');
      expect(
        (await repo.loadStyleCategories(city: 'Bangalore'))
            .map((c) => c.name),
        ['Bridal Wear'],
      );
    });

    test('no /api/home yet: no designers and no style row', () async {
      final feed = await _server(categories: _adminCategories)
          .loadHomeFeed(city: 'Bangalore');
      expect(feed.nearbyDesigners, isEmpty);
      expect(feed.topDesigners, isEmpty);
      expect(feed.stores, isEmpty);
      expect(feed.heroSlides, isEmpty);
      // Designer categories never fill Explore by Style.
      expect(feed.styleCategories, isEmpty);
    });

    test(
      'admin slides are read; a slide without a picture is skipped',
      () async {
        final feed = await _server(
          home: {
            'heroSlides': [
              {
                'id': 1,
                'title': 'Diwali Edit',
                'imageUrl': 'https://cdn/x.jpg',
              },
              {'id': 2, 'title': 'No picture'},
            ],
          },
        ).loadHomeFeed(city: 'Bangalore');
        expect(feed.heroSlides.single.title, 'Diwali Edit');
      },
    );

    test('a style without a name is skipped', () async {
      final styles = await _server(
        home: {
          'styleCategories': [
            {'id': 'a', 'name': 'Sarees'},
            {'id': 'b', 'name': ' '},
            {'id': 'c', 'name': 'Gowns'},
          ],
        },
      ).loadStyleCategories(city: 'Pune');
      expect(styles.map((c) => c.name), ['Sarees', 'Gowns']);
    });

    test('a server error is not hidden as an empty home', () async {
      expect(
        _server(
          home: {'message': 'Down'},
          homeStatus: 500,
        ).loadHomeFeed(city: 'Pune'),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('admin content routes', () {
    test('Explore by Style is the admin style list, never the designer '
        'categories', () async {
      final designerCategories = {
        'categories': [
          {'id': 'd1', 'name': 'Saree'},
          {'id': 'd2', 'name': 'Bridal Wear'},
        ],
      };
      final repo = ApiDiscoveryRepository(
        _client({
          '/api/home': {
            'heroSlides': [
              {
                'title': 'Bridal',
                'imageUrl': 'https://cdn/s.jpg',
                'styleId': 's1',
              },
            ],
            'styleCategories': [
              {'id': 's1', 'name': 'Lehengas', 'imageUrl': 'https://cdn/l.jpg'},
            ],
          },
          '/api/categories': designerCategories,
        }),
      );
      final feed = await repo.loadHomeFeed(city: 'Pune');
      expect(feed.styleCategories.single.name, 'Lehengas');
      expect(feed.heroSlides.single.styleId, feed.styleCategories.single.id);
      expect((await repo.loadStyleCategories(city: 'Pune')).single.id, 's1');

      // No /api/home yet: no style row, even with designer categories.
      final none = ApiDiscoveryRepository(
        _client({'/api/categories': designerCategories}),
      );
      expect((await none.loadHomeFeed(city: 'Pune')).styleCategories, isEmpty);
      expect(await none.loadStyleCategories(city: 'Pune'), isEmpty);
    });

    test('/api/search/filters gives the Filters categories', () async {
      final repo = ApiDiscoveryRepository(
        _client({
          '/api/search/filters': {
            'categories': [
              {'id': 'f1', 'label': 'Bridal Wear', 'iconKey': 'bridal'},
              {'id': 'f2', 'label': 'Kurtis'},
              {'id': 'f3', 'label': ' '},
            ],
          },
        }),
      );
      final options = await repo.loadFilterOptions();
      expect(options.categories.map((c) => c.label), ['Bridal Wear', 'Kurtis']);
      expect(options.categories.last.iconKey, 'other');
      // Distances and price stay the app's.
      expect(options.distancesKm, isNotEmpty);

      // No route yet: no categories (never a sample list).
      final none = await ApiDiscoveryRepository(_client({}))
          .loadFilterOptions();
      expect(none.categories, isEmpty);
      expect(none.distancesKm, isNotEmpty);
    });

    test('/api/banners: only known, non-empty slots', () async {
      final banners = await ApiBannerRepository(
        _client({
          '/api/banners': {
            'bookings_promo': 'https://cdn/p.jpg',
            'services_hero': '',
            'unknown_slot': 'https://cdn/x.jpg',
          },
        }),
      ).loadBanners();
      expect(banners, {'bookings_promo': 'https://cdn/p.jpg'});
      expect(await ApiBannerRepository(_client({})).loadBanners(), isEmpty);
    });

    test('/api/categories/designer first, then /api/categories', () async {
      final fromNew = await ApiDesignerCatalogRepository(
        _client({
          '/api/categories/designer': {
            'categories': [
              {'id': 'c1', 'name': 'Bridal Wear'},
            ],
          },
          '/api/categories': {
            'categories': [
              {'id': 'old', 'name': 'Old List'},
            ],
          },
        }),
      ).loadCategories();
      expect(fromNew, ['Bridal Wear']);

      final fromOld = await ApiDesignerCatalogRepository(
        _client({
          '/api/categories': {
            'categories': [
              {'id': 'old', 'name': 'Old List'},
            ],
          },
        }),
      ).loadCategories();
      expect(fromOld, ['Old List']);

      // No admin categories: an empty list, never the sample one.
      expect(
        await ApiDesignerCatalogRepository(_client({})).loadCategories(),
        isEmpty,
      );
      // A server error is reported, not hidden.
      final down = ApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((_) async => http.Response('{}', 500)),
      );
      expect(
        ApiDesignerCatalogRepository(down).loadCategories(),
        throwsA(isA<ApiException>()),
      );
    });

    test('designer dashboard promos and tip from the admin', () {
      final content = ApiDesignerDashboardRepository.adminContentFromJson(
        ApiMap({
          'promos': [
            {
              'id': 'p1',
              'title': 'Post now',
              'subtitle': 'Share',
              'buttonLabel': 'Create Post',
              'action': 'createPost',
              'imageUrl': 'https://cdn/p.jpg',
            },
            {'id': 'p2', 'title': 'Bad', 'action': 'launchRocket'},
          ],
          'tip': null,
        }),
      )!;
      expect(content.promos.single.action, DashboardAction.createPost);
      expect(content.tip, isNull);
      // An older answer without the fields: built-in ones are kept.
      expect(
        ApiDesignerDashboardRepository.adminContentFromJson(
          ApiMap({'stats': {}}),
        ),
        isNull,
      );
    });
  });

  group('Home with the real server', () {
    testWidgets('no designers or slides: admin styles and fixed sections '
        'still show', (tester) async {
      await _pumpHome(
        tester,
        _server(
          // Designer categories must not appear in Explore by Style.
          categories: [
            {'id': 'd1', 'name': 'Saree'},
          ],
          home: {'styleCategories': _adminCategories},
        ),
      );

      // No admin slide: no banner, never the sample pictures.
      expect(find.byType(HeroCarouselBanner), findsNothing);
      expect(
        find.text(MockDiscoveryRepository.sampleSlides.first.title),
        findsNothing,
      );
      expect(find.text('Explore by Style'), findsOneWidget);
      expect(find.text('Bridal Couture'), findsOneWidget);
      expect(find.text('Kids Wear'), findsOneWidget);
      // The built-in categories are never used against the server.
      expect(find.text('Lehengas'), findsNothing);
      expect(find.text('Saree'), findsNothing);

      await _scrollTo(
        tester,
        find.text('No designers near ${Session.city} yet.'),
      );
      await _scrollTo(tester, find.byType(BecomeDesignerBanner));
      expect(find.text('Top Designers'), findsNothing);
      expect(find.text('Stores'), findsNothing);
      await tester.pumpWidget(const SizedBox()); // stop the slider timer
    });

    testWidgets('admin slides replace the default ones', (tester) async {
      await _pumpHome(
        tester,
        _server(
          home: {
            'heroSlides': [
              {
                'id': 's1',
                'title': 'Admin Banner',
                'imageUrl': 'https://cdn/a.jpg',
              },
            ],
          },
        ),
      );
      expect(find.text('Admin Banner'), findsOneWidget);
      expect(
        find.text(MockDiscoveryRepository.sampleSlides.first.title),
        findsNothing,
      );
      // No admin categories: the style row is hidden, not filled in.
      expect(find.text('Explore by Style'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
