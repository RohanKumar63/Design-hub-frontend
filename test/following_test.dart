import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/user/following/data/api_follow_repository.dart';
import 'package:design_hub/features/user/following/presentation/follow_store.dart';
import 'package:design_hub/features/user/following/presentation/widgets/following_section.dart';

/// A server like the live one (2026-11-15): follow routes, `/social`,
/// `/api/stores/{id}`; no following list unless [withList].
class _Server {
  _Server({this.withList = false});

  final bool withList;
  final calls = <String>[];

  /// What the server says the customer follows.
  final following = <String>{};

  ApiClient get client => ApiClient(
    baseUrl: 'https://api.test',
    client: MockClient((r) async {
      calls.add('${r.method} ${r.url.path}');
      http.Response json(Object b, [int s = 200]) => http.Response(
        jsonEncode(b),
        s,
        headers: {'content-type': 'application/json'},
      );
      final m = RegExp(r'^/api/stores/(\d+)(/\w+)?$').firstMatch(r.url.path);
      if (r.url.path == '/api/profile/following') {
        if (!withList) return json({'message': 'Route not found'}, 404);
        return json({
          'stores': [for (final id in following) _store(id)],
        });
      }
      if (m == null) return json({'message': 'Route not found'}, 404);
      final id = m[1]!;
      if (id == '404') return json({'message': 'Store not found'}, 404);
      switch ((r.method, m[2])) {
        case ('PUT', '/follow'):
          following.add(id);
          return json({'success': true});
        case ('DELETE', '/follow'):
          following.remove(id);
          return json({'success': true});
        case ('GET', '/social'):
          return json({
            'designerId': int.parse(id),
            'followerCount': 1,
            'followedByMe': following.contains(id),
          });
        case ('GET', null):
          return json({'success': true, 'store': _store(id)});
      }
      return json({'message': 'Route not found'}, 404);
    }),
  );

  static Map<String, Object?> _store(String id) => {
    'designerId': int.parse(id),
    'businessName': 'Store $id',
    'category': 'Bridal Wear',
    'profilePhotoUrl': '/api/stores/$id/photo',
    'personalInfo': {'displayName': 'Rk collection $id'},
  };
}

void _signIn() => Session.signIn(
  const SignedInUser(
    id: 'u1',
    role: UserRole.user,
    fullName: 'Gautam',
    email: 'gautam@gmail.com',
    city: 'Noida',
  ),
);

void main() {
  setUp(_signIn);
  tearDown(Session.signOut);

  group('ApiFollowRepository', () {
    test('follow / unfollow go to the server', () async {
      final server = _Server();
      final repo = ApiFollowRepository(server.client);
      await repo.setFollowing('7', follow: true);
      expect(server.calls, contains('PUT /api/stores/7/follow'));
      await repo.setFollowing('7', follow: false);
      expect(server.calls, contains('DELETE /api/stores/7/follow'));
    });

    test('followed stores: newest first, with name, photo, category', () async {
      final server = _Server();
      final repo = ApiFollowRepository(server.client);
      await repo.setFollowing('7', follow: true);
      await repo.setFollowing('19', follow: true);
      final list = await repo.loadFollowedStores();
      expect([for (final s in list) s.id], ['19', '7']);
      expect(list.first.name, 'Store 19');
      expect(list.first.handle, 'rkcollection19');
      expect(list.first.category, 'Bridal Wear');
      expect(list.first.avatarUrl, '/api/stores/19/photo');
      expect(await repo.loadFollowing(), {'7', '19'});
    });

    test('unfollowed elsewhere or deleted: dropped from the list', () async {
      final server = _Server();
      final repo = ApiFollowRepository(server.client);
      for (final id in ['7', '19', '404']) {
        await FollowedIdsStore.save('u1', [
          id,
          ...await FollowedIdsStore.load('u1'),
        ]);
      }
      server.following.add('7'); // 19 was unfollowed on another phone
      final list = await repo.loadFollowedStores();
      expect([for (final s in list) s.id], ['7']);
      expect(await FollowedIdsStore.load('u1'), ['7']);
    });

    test('each account has its own list', () async {
      final repo = ApiFollowRepository(_Server().client);
      await repo.setFollowing('7', follow: true);
      Session.signIn(
        const SignedInUser(
          id: 'u2',
          role: UserRole.user,
          fullName: 'Other',
          email: 'other@gmail.com',
          city: 'Noida',
        ),
      );
      expect(await repo.loadFollowedStores(), isEmpty);
    });

    test('once the server lists follows, that list is used', () async {
      final server = _Server(withList: true)..following.addAll({'7', '19'});
      final list = await ApiFollowRepository(server.client)
          .loadFollowedStores();
      expect({for (final s in list) s.id}, {'7', '19'});
      expect(server.calls, isNot(contains('GET /api/stores/7/social')));
    });
  });

  group('Profile → Following section', () {
    Future<void> pump(WidgetTester tester, FollowStore store) async {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: FollowingSection(store: store),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the followed stores with a count and See all', (
      tester,
    ) async {
      final server = _Server()..following.addAll({'7', '19'});
      FollowedIdsStore.memory = {
        'following.u1': ['19', '7'],
      };
      await pump(tester, FollowStore(ApiFollowRepository(server.client)));
      expect(find.text('FOLLOWING (2)'), findsOneWidget);
      expect(find.text('See all'), findsOneWidget);
      expect(find.text('Store 19'), findsOneWidget);
      expect(find.text('Store 7'), findsOneWidget);
    });

    testWidgets('nobody followed: a short explanation, no See all', (
      tester,
    ) async {
      await pump(tester, FollowStore(ApiFollowRepository(_Server().client)));
      expect(find.text('FOLLOWING'), findsOneWidget);
      expect(find.text('See all'), findsNothing);
      expect(find.textContaining('Designers you follow show here'), findsOne);
    });

    testWidgets('following someone elsewhere adds them at once', (
      tester,
    ) async {
      final store = FollowStore(ApiFollowRepository(_Server().client));
      await pump(tester, store);
      store.toggle('7').ignore();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      await tester.pump();
      expect(find.text('FOLLOWING (1)'), findsOneWidget);
    });
  });
}
