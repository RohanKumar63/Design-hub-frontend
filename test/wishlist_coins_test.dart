import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/features/user/rewards/data/mock_rewards_repository.dart';
import 'package:design_hub/features/user/wishlist/data/mock_wishlist_repository.dart';
import 'package:design_hub/features/user/wishlist/presentation/wishlist_store.dart';

import 'support/test_session.dart';

Future<void> _open(WidgetTester tester, String route) async {
  tester.view.physicalSize = const Size(402, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  signInFor(route);
  appRouter.go(route);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  setUp(() {
    MockBackend.resetContent();
    Services.instance = Services.mock();
  });

  group('wishlist store', () {
    test('a heart saves, shows everywhere, and unsaves', () async {
      final store = WishlistStore(MockWishlistRepository());
      await store.ensureLoaded();
      expect(store.count, 0);
      expect(await store.toggle('aarna-couture'), isTrue);
      expect(store.isSaved('aarna-couture'), isTrue);
      final list = await store.repository.loadWishlist();
      expect(list.single.id, 'aarna-couture');
      await store.toggle('aarna-couture');
      expect(store.count, 0);
    });

    test('a refused save flips the heart back', () async {
      final store = WishlistStore(MockWishlistRepository(simulateError: true));
      expect(await store.toggle('aarna-couture'), isFalse);
      expect(store.isSaved('aarna-couture'), isFalse);
    });
  });

  testWidgets('Wishlist page lists saved stores; un-hearting removes one', (
    tester,
  ) async {
    final name = MockBackend.designer('aarna-couture')!.name;
    await tester.runAsync(
      () => Services.instance.wishlist.toggle('aarna-couture'),
    );
    await _open(tester, AppRoutes.userWishlist);
    expect(find.text(name), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Remove from favourites').first);
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(find.text(name), findsNothing);
    expect(find.textContaining('No saved designers yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Coins page: balance, ways to earn, history', (tester) async {
    late int balance;
    await tester.runAsync(
      () async =>
          balance = (await const MockRewardsRepository().loadCoins()).balance,
    );
    await _open(tester, AppRoutes.userCoins);
    expect(find.text('How to earn'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Welcome bonus'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Coin balance: $balance coins')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bookings "See all" opens the full lists', (tester) async {
    await _open(tester, AppRoutes.bookings);
    await tester.tap(find.bySemanticsLabel('See all upcoming bookings'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('Upcoming Bookings'), findsOneWidget);
    expect(find.text('View Details'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
