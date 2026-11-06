import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/mock/mock_coupon_offers.dart';
import 'package:design_hub/core/utils/redeem_qr.dart';
import 'package:design_hub/features/designer/coupons/data/mock_designer_coupon_repository.dart';
import 'package:design_hub/features/designer/coupons/domain/designer_coupon.dart';
import 'package:design_hub/features/user/rewards/data/mock_wallet_repository.dart';
import 'package:design_hub/features/user/rewards/domain/wallet.dart';

import 'support/test_session.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _open(WidgetTester tester, String route) async {
  tester.view.physicalSize = const Size(402, 1800);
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
  const store = MockDesignerCouponRepository();

  setUp(() {
    MockBackend.resetContent();
    MockWalletRepository.reset();
    Services.instance = Services.mock();
  });

  test('QR text round-trips; typed IDs are tidied', () {
    expect(RedeemQr.parse(RedeemQr.encode('abc23xyz')), 'abc23xyz');
    expect(RedeemQr.parse(' flz k7qm x4pf '), 'FLZ-K7QM-X4PF');
    expect(RedeemQr.parse('   '), isEmpty);
  });

  test('redemption IDs are long, random and catch typos', () {
    final ids = {
      for (var i = 0; i < 500; i++) RedemptionId.generate(Random.secure()),
    };
    expect(ids.length, 500);
    for (final id in ids) {
      expect(
        id,
        matches(RegExp(r'^FLZ-[2-9A-HJKMNP-Z]{4}-[2-9A-HJKMNP-Z]{4}$')),
      );
      expect(RedemptionId.isValid(id), isTrue);
    }
    const id = 'FLZ-H4WN-8ZED';
    expect(RedemptionId.isValid(id), isTrue);
    expect(RedemptionId.isValid('flz h4wn 8zed'), isTrue);
    // Every single-character slip is caught.
    final chars = id.replaceAll('-', '').substring(3);
    for (var i = 0; i < chars.length; i++) {
      for (final c in RedemptionId.alphabet.split('')) {
        if (c == chars[i]) continue;
        final typo = chars.replaceRange(i, i + 1, c);
        expect(RedemptionId.isValid('FLZ$typo'), isFalse, reason: typo);
      }
    }
    // Two neighbours swapped.
    expect(RedemptionId.isValid('FLZ-4HWN-8ZED'), isFalse);
  });

  test('same code for everyone, own redemption ID and QR each', () async {
    final w = await wallet.loadDesignerWallet('aarna-couture');
    final offer = w.coupons.firstWhere((c) => c.discountPercent == 15);
    final mine = await wallet.unlockCoupon(offer.id);
    final other = MockCouponOffers.unlock(
      MockCouponOffers.byId(offer.id)!,
      customerId: 'rahul',
      customerName: 'Rahul Mehta',
    );
    expect(mine.code, other.code);
    expect(mine.redemptionId, isNot(other.id));
    expect(mine.qrToken, isNot(other.token));
    expect(mine.qrToken!.length, 20);
  });

  test('redeeming one customer\'s coupon leaves the others alone', () async {
    final w = await wallet.loadDesignerWallet('aarna-couture');
    final offer = w.coupons.firstWhere((c) => c.discountPercent == 15);
    final mine = await wallet.unlockCoupon(offer.id);
    final other = MockCouponOffers.unlock(
      MockCouponOffers.byId(offer.id)!,
      customerId: 'rahul',
      customerName: 'Rahul Mehta',
    );
    final redeemedBefore = MockCouponOffers.byId(offer.id)!.redeemed;

    // The store scans the customer's QR.
    final found = await store.findRedemption(
      RedeemQr.parse(RedeemQr.encode(mine.qrToken!)),
    );
    expect(found.id, mine.redemptionId);
    expect(found.status, RedemptionStatus.ready);

    // Under the minimum order (₹4,999): refused.
    await expectLater(
      store.redeem(found.id, billAmount: 3000),
      throwsA(isA<RedemptionException>()),
    );

    final done = await store.redeem(found.id, billAmount: 6000);
    expect(done.status, RedemptionStatus.used);
    expect(done.discountOn(6000), 900);
    expect(MockCouponOffers.byId(offer.id)!.redeemed, redeemedBefore + 1);

    // The customer sees it used; the other customer's is still ready.
    final now = await wallet.loadCoupon(offer.id);
    expect(now.state, CouponState.used);
    expect(now.usedAt, isNotNull);
    expect(
      (await store.findRedemption(other.id)).status,
      RedemptionStatus.ready,
    );

    // Scanning it again cannot apply it twice.
    await expectLater(
      store.redeem(found.id, billAmount: 6000),
      throwsA(
        isA<RedemptionException>().having(
          (e) => e.message,
          'message',
          contains('already redeemed'),
        ),
      ),
    );
  });

  test('another store\'s coupon or an unknown ID is refused', () async {
    // Style by Neha's; the mock designer is Aarna.
    await expectLater(
      store.findRedemption(MockCouponOffers.seedMineUsed),
      throwsA(
        isA<RedemptionException>().having(
          (e) => e.message,
          'message',
          contains('another store'),
        ),
      ),
    );
    await expectLater(
      store.findRedemption(RedemptionId.fromBody('ZZZZZZZ')),
      throwsA(isA<RedemptionException>()),
    );
  });

  testWidgets('designer: type the ID, check the bill, redeem', (tester) async {
    await _open(tester, AppRoutes.designerCouponRedeem);
    expect(find.text('Scan customer\'s QR'), findsOneWidget);
    // Seeded redemptions of Aarna Couture.
    expect(find.text('Ananya Iyer'), findsOneWidget);

    // A typo is stopped on the phone.
    await tester.enterText(find.byType(TextField), 'flz-h4wn-8zeh');
    await tester.tap(find.text('Check Coupon'));
    await _settle(tester);
    expect(find.textContaining('This ID is not right'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'flz h4wn 8zed');
    await tester.tap(find.text('Check Coupon'));
    await _settle(tester);
    expect(find.text('Valid coupon'), findsOneWidget);
    expect(find.text('Priya Sharma'), findsOneWidget);

    // 20% OFF needs a bill of ₹7,999 or more.
    await tester.enterText(find.byType(TextField), '5000');
    await tester.pump();
    await tester.tap(find.text('Redeem 20% OFF'));
    await _settle(tester);
    expect(find.textContaining('at least ₹7,999'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '10000');
    await tester.pump();
    expect(find.text('−₹2,000'), findsOneWidget);
    expect(find.text('₹8,000'), findsOneWidget);
    await tester.tap(find.text('Redeem 20% OFF'));
    await _settle(tester);
    expect(find.text('Coupon Redeemed'), findsOneWidget);
    expect(find.text('Redeemed'), findsOneWidget);
    expect(find.text('Scan Next Coupon'), findsOneWidget);

    // Back on the counter page, it is in the recent list.
    await tester.tap(find.text('Scan Next Coupon'));
    await _settle(tester);
    expect(find.text('Priya Sharma'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('designer: a used coupon says so and cannot be redeemed', (
    tester,
  ) async {
    await _open(
      tester,
      AppRoutes.designerRedemption(MockCouponOffers.seedAnanya),
    );
    expect(find.text('Already redeemed'), findsOneWidget);
    expect(find.textContaining('Redeem 15% OFF'), findsNothing);
    expect(find.text('Scan Next Coupon'), findsOneWidget);
  });

  testWidgets('customer: My Coupons shows Show QR and the used date', (
    tester,
  ) async {
    await _open(tester, AppRoutes.userMyCoupons);
    expect(find.text('Show QR'), findsOneWidget);
    expect(find.text('AARNA10'), findsOneWidget);
    expect(find.text(MockCouponOffers.seedMine), findsOneWidget);
    await tester.tap(find.text('Used (1)'));
    await tester.pump();
    expect(find.textContaining('Redeemed on'), findsOneWidget);

    await tester.tap(find.text('Active (1)'));
    await tester.pump();
    await tester.tap(find.text('Show QR'));
    await _settle(tester);
    expect(find.text('REDEMPTION ID'), findsOneWidget);
    expect(find.text(MockCouponOffers.seedMine), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
