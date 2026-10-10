import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/features/user/designer_profile/data/mock_designer_repository.dart';
import 'package:design_hub/features/user/designer_profile/domain/designer_repository.dart';
import 'package:design_hub/features/user/discovery/data/mock_discovery_repository.dart';
import 'package:design_hub/features/user/feed/data/mock_feed_repository.dart';
import 'package:design_hub/features/user/feed/domain/feed_models.dart';
import 'package:design_hub/features/user/following/data/mock_follow_repository.dart';
import 'package:design_hub/features/user/following/domain/follow_repository.dart';
import 'package:design_hub/features/user/following/presentation/follow_store.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _openRoute(WidgetTester tester, String location) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  appRouter.go(location);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await tester.pump(const Duration(milliseconds: 900));
  await tester.pumpAndSettle();
}

/// Refuses every follow change.
class _FailingFollows implements FollowRepository {
  @override
  Future<Set<String>> loadFollowing() async => {};

  @override
  Future<void> setFollowing(String designerId, {required bool follow}) =>
      Future.error(Exception('offline'));
}

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });
  // Fresh follow state per test.
  setUp(() => Services.instance = Services.mock());

  group('one designer id = one designer everywhere', () {
    const discovery = MockDiscoveryRepository();
    const designers = MockDesignerRepository();

    test('every card on home and search opens its own store', () async {
      final home = await discovery.loadHomeFeed(city: 'Bangalore');
      final search = await discovery.searchDesigners(query: '', city: '');
      final suggestions = await discovery.loadSearchSuggestions(city: '');
      final cards = <String, String>{
        for (final d in [...home.topDesigners, ...home.nearbyDesigners])
          d.id: d.name,
        for (final d in search) d.id: d.name,
        for (final d in suggestions.featuredDesigners) d.id: d.name,
        for (final r in home.reels) r.designerId: r.designerName,
      };
      expect(cards, isNotEmpty);
      for (final MapEntry(key: id, value: name) in cards.entries) {
        final store = await designers.loadProfile(id);
        expect(store.id, id);
        expect(store.name, name, reason: 'card "$name" opened "${store.name}"');
      }
    });

    test('every feed author opens their own store', () async {
      final feed = await MockFeedRepository(follows: MockFollowRepository())
          .loadFeed(FeedFilter.forYou);
      expect(
        feed.posts.map((p) => p.designerId).toSet().length,
        greaterThan(2),
        reason: 'feed should show posts from many designers',
      );
      for (final post in feed.posts) {
        final store = await designers.loadProfile(post.designerId);
        expect(MockBackend.designer(store.id)!.handle, post.handle);
      }
    });

    test('two designers get two different stores', () async {
      final a = await designers.loadProfile('aarna-couture');
      final b = await designers.loadProfile('house-of-sana');
      expect(a.name, isNot(b.name));
      expect(a.bannerUrl, isNot(b.bannerUrl));
      expect(
        a.services.map((s) => s.title),
        isNot(b.services.map((s) => s.title)),
      );
    });

    test('unknown id is reported, not replaced by a fake store', () {
      expect(
        designers.loadProfile('nope'),
        throwsA(isA<DesignerNotFoundException>()),
      );
    });
  });

  group('follow', () {
    test('Following filter shows only followed designers', () async {
      final follows = MockFollowRepository();
      final feed = MockFeedRepository(follows: follows);
      final page = await feed.loadFeed(FeedFilter.following);
      final ids = await follows.loadFollowing();
      expect(page.posts, isNotEmpty);
      expect(page.posts.every((p) => ids.contains(p.designerId)), isTrue);
      expect(page.followed.map((d) => d.id).toSet(), ids);
    });

    test('a refused follow is rolled back', () async {
      final store = FollowStore(_FailingFollows());
      await store.ensureLoaded();
      final ok = await store.toggle('aarna-couture');
      expect(ok, isFalse);
      expect(store.isFollowing('aarna-couture'), isFalse);
    });

    testWidgets('following on a store page shows up in the feed', (
      tester,
    ) async {
      final designer = MockBackend.designers.firstWhere(
        (d) => !MockBackend.initialFollowing.contains(d.id),
      );

      await _openRoute(tester, AppRoutes.designerProfile(designer.id));
      expect(find.text(designer.name), findsOneWidget);
      await tester.tap(find.text('Follow'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Following'), findsOneWidget);
      expect(Services.instance.followStore.isFollowing(designer.id), isTrue);

      await _openRoute(tester, AppRoutes.feed);
      expect(find.text(designer.handle), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('tapping a feed author opens that designer', (tester) async {
    await _openRoute(tester, AppRoutes.feed);
    // Real async (the mock has a delay); the fake test clock would hang.
    final page = await tester.runAsync(
      () => Services.instance.feed.loadFeed(FeedFilter.forYou),
    );
    final post = page!.posts.first;
    final author = MockBackend.designer(post.designerId)!;

    // The handle is shown in both the followed row and the post header;
    // the post header is the last one.
    await tester.tap(find.text(post.handle).last);
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(find.text(author.name), findsOneWidget);
    expect(find.text('Store Information'), findsOneWidget);
  });

  group("store Post tab = that designer's feed posts", () {
    test('each store gets exactly its own posts', () async {
      final feed = MockFeedRepository(follows: MockFollowRepository());
      for (final d in MockBackend.designers) {
        final posts = await feed.loadDesignerPosts(d.id);
        expect(
          posts.map((p) => p.id),
          unorderedEquals(d.posts.map((p) => p.id)),
        );
        expect(posts.every((p) => p.designerId == d.id), isTrue);
      }
      expect(await feed.loadDesignerPosts('nope'), isEmpty);
    });

    test('a like on the store shows in the feed', () async {
      final feed = MockFeedRepository(follows: MockFollowRepository());
      final post = (await feed.loadDesignerPosts('aarna-couture')).first;
      await feed.setLiked(post.id, liked: true);
      final page = await feed.loadFeed(FeedFilter.forYou);
      expect(page.posts.firstWhere((p) => p.id == post.id).liked, isTrue);
    });

    testWidgets("Post tab shows the designer's post", (tester) async {
      final d = MockBackend.designers.firstWhere((d) => d.posts.isNotEmpty);
      await _openRoute(tester, AppRoutes.designerProfile(d.id, tab: 'post'));
      expect(tester.takeException(), isNull);
      expect(find.text(d.posts.first.title), findsOneWidget);
      expect(find.text('Posts coming soon'), findsNothing);
    });

    testWidgets('designer without posts says so', (tester) async {
      final d = MockBackend.designers.firstWhere((d) => d.posts.isEmpty);
      await _openRoute(tester, AppRoutes.designerProfile(d.id, tab: 'post'));
      expect(find.text('No posts yet.'), findsOneWidget);
    });
  });

  testWidgets('a removed designer shows a clear message', (tester) async {
    await _openRoute(tester, AppRoutes.designerProfile('removed-designer'));
    expect(find.text('This designer is no longer available.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
