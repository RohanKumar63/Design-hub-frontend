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
import 'package:design_hub/features/user/feed/presentation/widgets/feed_post_card.dart';
import 'package:design_hub/features/user/following/data/mock_follow_repository.dart';
import 'package:design_hub/features/user/following/domain/follow_repository.dart';
import 'package:design_hub/features/user/following/presentation/follow_store.dart';

import 'support/test_session.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 900));
  await tester.pumpAndSettle();
}

Future<void> _openRoute(WidgetTester tester, String location) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  signInFor(location);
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
      // One load per store: every load waits the mock's network delay.
      final storeIds = <String, String>{};
      for (final post in feed.posts) {
        final storeId = storeIds[post.designerId] ??=
            (await designers.loadProfile(post.designerId)).id;
        expect(MockBackend.designer(storeId)!.handle, post.handle);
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

    // The handle is also in the followed row; tap the first post's header.
    await tester.tap(
      find.descendant(
        of: find.byType(FeedPostCard).first,
        matching: find.text(post.handle),
      ),
    );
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

    testWidgets("Post tab is a grid; a tile opens the feed at it", (
      tester,
    ) async {
      final d = MockBackend.designer('aarna-couture')!;
      await _openRoute(tester, AppRoutes.designerProfile(d.id, tab: 'post'));
      expect(tester.takeException(), isNull);
      final tiles = find.bySemanticsLabel(RegExp(r', \d+ photos?$'));
      expect(tiles, findsNWidgets(d.posts.length));

      final posts = await tester.runAsync(
        () => Services.instance.feed.loadDesignerPosts(d.id),
      );
      final last = posts!.last;
      final tile = find.bySemanticsLabel(
        '${last.title}, ${last.mediaUrls.length} '
        '${last.mediaUrls.length == 1 ? 'photo' : 'photos'}',
      );
      await tester.ensureVisible(tile.last);
      await tester.pumpAndSettle();
      await tester.tap(tile.last);
      await _settle(tester);

      expect(find.text('Posts'), findsOneWidget);
      expect(find.text(d.handle), findsWidgets);
      // Opened scrolled to the tapped (last) post, not at the top.
      final list = tester.state<ScrollableState>(find.byType(Scrollable).first);
      expect(list.position.pixels, greaterThan(0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('designer without posts says so', (tester) async {
      final follows = MockFollowRepository();
      final mock = Services.mock();
      Services.instance = Services(
        discovery: mock.discovery,
        designers: mock.designers,
        feed: MockFeedRepository(follows: follows, simulateEmpty: true),
        portfolio: mock.portfolio,
        availability: mock.availability,
        reels: mock.reels,
        follows: follows,
      );
      await _openRoute(
        tester,
        AppRoutes.designerProfile('aarna-couture', tab: 'post'),
      );
      expect(find.text('No posts yet.'), findsOneWidget);
    });
  });

  testWidgets('a removed designer shows a clear message', (tester) async {
    await _openRoute(tester, AppRoutes.designerProfile('removed-designer'));
    expect(find.text('This designer is no longer available.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
