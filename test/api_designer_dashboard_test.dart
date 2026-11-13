import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/features/designer/content/data/api_content_repository.dart';
import 'package:design_hub/features/designer/dashboard/data/api_designer_dashboard_repository.dart';
import 'package:design_hub/features/designer/dashboard/domain/designer_dashboard.dart';
import 'package:design_hub/features/designer/dashboard/presentation/screens/designer_dashboard_screen.dart';
import 'package:design_hub/features/designer/store_setup/data/api_designer_store.dart';
import 'package:design_hub/features/designer/store_setup/data/api_store_setup_repository.dart';
import 'package:design_hub/features/designer/store_setup/data/store_setup_draft_store.dart';
import 'package:design_hub/features/designer/store_setup/domain/store_setup_models.dart';

/// [me] answers `/api/auth/designer/me`: a map, or an int status code.
ApiDesignerDashboardRepository _repo({
  required Object me,
  Object store = const {},
  Map<String, Object> admin = const {},
}) {
  final api = ApiClient(
    baseUrl: 'https://api.test',
    client: MockClient((r) async {
      http.Response json(Object b, [int s = 200]) => http.Response(
        jsonEncode(b),
        s,
        headers: {'content-type': 'application/json'},
      );
      if (admin[r.url.path] case final body?) return json(body);
      switch (r.url.path) {
        case '/api/auth/designer/me':
          return me is int ? json({'message': 'down'}, me) : json({'user': me});
        case '/api/designer/store':
          return store is int
              ? json({'message': 'No store'}, store)
              : json(store);
      }
      return json({'message': 'Not found'}, 404);
    }),
  );
  final s = ApiDesignerStore(api);
  return ApiDesignerDashboardRepository(
    store: s,
    setup: ApiStoreSetupRepository(api),
    content: ApiContentRepository(s),
  );
}

class _NotSetUp implements DesignerDashboardRepository {
  @override
  Future<DesignerDashboard> loadDashboard() async =>
      throw const StoreNotSetUpException();
}

void main() {
  tearDown(StoreSetupDraftStore.clear);

  test('store not set up → StoreNotSetUpException', () async {
    await expectLater(
      _repo(me: {'setupRequired': true}).loadDashboard(),
      throwsA(isA<StoreNotSetUpException>()),
    );
    await expectLater(
      _repo(me: {'setupCompleted': false}).loadDashboard(),
      throwsA(isA<StoreNotSetUpException>()),
    );
    // No store on the server yet.
    await expectLater(
      _repo(me: {'setupRequired': false}, store: 404).loadDashboard(),
      throwsA(isA<StoreNotSetUpException>()),
    );
  });

  test('server unreachable with an unpublished setup → setup', () async {
    StoreSetupDraftStore.basicInfo = const StoreBasicInfo(
      brandName: 'Asha Studio',
      category: 'Bridal Wear',
      experience: '3–5 years',
      mobile: '9876543210',
    );
    await expectLater(
      _repo(me: 503).loadDashboard(),
      throwsA(isA<StoreNotSetUpException>()),
    );
  });

  test('a live store shows only its own data, no sample data', () async {
    final d = await _repo(
      me: {'setupRequired': false, 'setupCompleted': true},
      store: {
        'store': {
          'basicInfo': {
            'businessName': 'Asha Studio',
            'tagline': 'Handmade bridal',
          },
          'posts': [
            {'id': 'p1'},
            {'id': 'p2'},
          ],
        },
      },
    ).loadDashboard();
    expect(d.store.name, 'Asha Studio');
    expect(d.store.tagline, 'Handmade bridal');
    expect(d.stats.posts, 2);
    expect(d.stats.followers, 0);
    expect(d.stats.totalViews, 0);
    expect(d.upcomingBookings, isEmpty);
    expect(d.trend, isNull);
    expect(d.store.name, isNot('Aarna Couture'));
  });

  test('admin designer slider and tip card reach the dashboard', () async {
    // The real answers (2026-11-14), plus a hidden slide and an unknown
    // button target.
    final d = await _repo(
      me: {'setupRequired': false, 'setupCompleted': true},
      store: {
        'store': {
          'basicInfo': {'businessName': 'Asha Studio'},
        },
      },
      admin: {
        '/api/designer-slides': {
          'slides': [
            {
              'id': 3,
              'title': 'Build Your Couture Portfolio',
              'subtitle': 'Organize your luxury collection by categories.',
              'buttonLabel': 'Collections',
              'buttonOpens': 'Collections',
              'imageUrl': 'https://x.test/api/designer-slides/images/3.webp',
              'isActive': true,
              'showSlide': true,
              'position': 3,
            },
            {
              'id': 2,
              'title': 'Offer Bespoke Tailoring & Couture',
              'subtitle': 'Set custom pricing.',
              'buttonLabel': 'Create Reel',
              'buttonOpens': 'Create Reel',
              'imageUrl': 'https://x.test/api/designer-slides/images/2.webp',
              'isActive': true,
              'showSlide': true,
              'position': 2,
            },
            {
              'id': 6,
              'title': 'test',
              'buttonLabel': 'tegdt',
              'buttonOpens': 'Availability',
              'isActive': true,
              'showSlide': true,
              'position': 4,
            },
            {
              'id': 7,
              'title': 'Hidden',
              'buttonOpens': 'Create Post',
              'showSlide': false,
              'position': 0,
            },
            {
              'id': 8,
              'title': 'Somewhere new',
              'buttonOpens': 'Something else',
              'position': 1,
            },
          ],
        },
        '/api/designer-slides/tip': {
          'tip': {
            'id': 1,
            'title': 'Boost Your Client Bookings',
            'content': 'Keep your studio hours updated.',
            'buttonLabel': 'View Bookings',
            'buttonOpens': 'Bookings',
            'isActive': true,
          },
        },
      },
    ).loadDashboard();
    expect(d.promos.map((p) => p.id), ['2', '3', '6']);
    expect(d.promos.map((p) => p.action), [
      DashboardAction.createReel,
      DashboardAction.portfolio,
      DashboardAction.availability,
    ]);
    expect(d.promos.first.imageUrl, contains('/designer-slides/images/2'));
    expect(d.tip!.title, 'Boost Your Client Bookings');
    expect(d.tip!.subtitle, 'Keep your studio hours updated.');
    expect(d.tip!.action, DashboardAction.bookings);
  });

  test('tip card turned off in the admin hides it', () {
    expect(
      ApiDesignerDashboardRepository.designerTipFromJson({
        'tip': {'title': 'Off', 'buttonOpens': 'Bookings', 'isActive': false},
      }),
      isNull,
    );
    expect(
      ApiDesignerDashboardRepository.designerTipFromJson({'tip': null}),
      isNull,
    );
  });

  testWidgets('the dashboard opens store setup when it is not set up', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/designer/home',
      routes: [
        GoRoute(
          path: '/designer/home',
          builder: (_, _) => DesignerDashboardScreen(repository: _NotSetUp()),
        ),
        GoRoute(
          path: '/designer/store-setup/basic-info',
          builder: (_, _) => const Text('SETUP'),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('SETUP'), findsOneWidget);
    expect(find.text('Could not load your dashboard.'), findsNothing);
  });
}
