import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/features/user/rewards/data/mock_wallet_repository.dart';
import 'package:design_hub/features/user/rewards/domain/wallet.dart';
import 'package:design_hub/features/user/rewards/presentation/like_rewards.dart';

import 'support/test_session.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _open(WidgetTester tester, String route) async {
  tester.view.physicalSize = const Size(402, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  signInFor(route);
  appRouter.go(route);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await _settle(tester);
}

void main() {
  const wallet = MockWalletRepository();

  setUp(() {
    MockWalletRepository.reset();
    MockBackend.resetContent();
    LikeRewards.resetRun();
    Services.instance = Services.mock();
  });

  group('earning', () {
    test('a like earns 1 coin from that designer, once per item', () async {
      final before = (await wallet.loadDesignerWallet('aarna-couture'))
          .coins
          .coins;
      final first = await wallet.earnForLike(
        designerId: 'aarna-couture',
        contentId: 'reel-x',
        isReel: true,
      );
      expect(first.earned, 1);
      expect(first.designerCoins, before + 1);
      // Liking the same reel again (after an unlike) pays nothing more.
      final again = await wallet.earnForLike(
        designerId: 'aarna-couture',
        contentId: 'reel-x',
        isReel: true,
      );
      expect(again.earned, 0);
      expect(again.designerCoins, before + 1);
      final summary = await wallet.loadWallet();
      expect(summary.activity.first.title, 'Liked a reel');
    });
  });

  group('coupons', () {
    test('unlocking spends that designer\'s coins and gives a code', () async {
      final w = await wallet.loadDesignerWallet('aarna-couture');
      final coupon = w.coupons.first; // 15 % (10 % is already unlocked)
      final unlocked = await wallet.unlockCoupon(coupon.id);
      expect(unlocked.state, CouponState.active);
      expect(unlocked.code, isNotEmpty);
      final after = await wallet.loadDesignerWallet('aarna-couture');
      expect(after.coins.coins, w.coins.coins - coupon.costCoins);
      expect(after.coupons.any((c) => c.id == coupon.id), isFalse);
      final mine = await wallet.loadMyCoupons();
      expect(mine.any((c) => c.id == coupon.id), isTrue);
    });

    test('not enough coins is refused with the amount missing', () async {
      final w = await wallet.loadDesignerWallet('kavya-designs'); // 15 coins
      await expectLater(
        wallet.unlockCoupon(w.coupons.first.id),
        throwsA(
          isA<CouponException>().having(
            (e) => e.message,
            'message',
            contains('more coins'),
          ),
        ),
      );
    });
  });

  testWidgets('the coin popup shows once per app run, likes keep earning', (
    tester,
  ) async {
    await _open(tester, AppRoutes.userCoins);
    final context = tester.element(find.text('My Wallet'));
    final before = MockWalletRepository.totalNow;

    // First coin after start: popup.
    LikeRewards.onLiked(
      context,
      designerId: 'aarna-couture',
      contentId: 'p-1',
      isReel: false,
    );
    await _settle(tester);
    expect(find.text('+1 Coin Earned!'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10)); // tap outside
    await _settle(tester);

    // Next like: no popup, coin still saved.
    LikeRewards.onLiked(
      context,
      designerId: 'style-by-neha',
      contentId: 'p-2',
      isReel: true,
    );
    await _settle(tester);
    expect(find.text('+1 Coin Earned!'), findsNothing);
    expect(MockWalletRepository.totalNow, before + 2);

    // A fresh app start shows it again.
    LikeRewards.resetRun();
    LikeRewards.onLiked(
      context,
      designerId: 'riwaaz-studio',
      contentId: 'p-3',
      isReel: false,
    );
    await _settle(tester);
    expect(find.text('+1 Coin Earned!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wallet → designer → coupon details → unlock → My Coupons', (
    tester,
  ) async {
    await _open(tester, AppRoutes.userCoins);
    expect(find.text('Total Coins'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('^Aarna Couture, ')));
    await _settle(tester);
    expect(find.text('Available Coupons'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp('^15% OFF')));
    await _settle(tester);
    expect(find.text('Coupon Details'), findsWidgets);
    await tester.tap(find.text('Unlock Coupon'));
    await _settle(tester);
    // The pass: shared code, this customer's own ID and the QR.
    expect(find.text('REDEMPTION ID'), findsOneWidget);
    expect(find.text('AARNA15'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^FLZ-\w{4}-\w{4}$')), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('How to Redeem'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
