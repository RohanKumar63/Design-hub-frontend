import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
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

void main() {
  const designer = MockDesignerCouponRepository();
  const wallet = MockWalletRepository();
  final inMonth = DateTime.now().add(const Duration(days: 30));

  setUp(() {
    MockBackend.resetContent();
    MockWalletRepository.reset();
    Services.instance = Services.mock();
  });

  test('a coupon the designer creates can be unlocked by customers', () async {
    final created = await designer.createCoupon(
      CouponDraft(
        discountPercent: 20,
        minOrder: 11999,
        costCoins: 100,
        validUntil: inMonth,
      ),
    );
    expect(created.status, DesignerCouponStatus.active);
    // AARNA20 is taken by the starting 20% coupon.
    expect(created.code, 'AARNA20B');

    final w = await wallet.loadDesignerWallet('aarna-couture'); // 120 coins
    final offer = w.coupons.singleWhere((c) => c.id == created.id);
    expect(offer.minOrder, 11999);
    expect(offer.costCoins, 100);
    expect(offer.code, isNull); // hidden until unlocked

    final unlocked = await wallet.unlockCoupon(created.id);
    expect(unlocked.code, 'AARNA20B');
    expect(
      (await wallet.loadDesignerWallet('aarna-couture')).coins.coins,
      w.coins.coins - 100,
    );
    expect((await designer.loadCoupon(created.id)).unlockedCount, 1);
  });

  test('paused or deleted coupons cannot be unlocked', () async {
    await designer.setActive('aarna-couture-c15', active: false);
    final w = await wallet.loadDesignerWallet('aarna-couture');
    expect(w.coupons.any((c) => c.id == 'aarna-couture-c15'), isFalse);
    await expectLater(
      wallet.unlockCoupon('aarna-couture-c15'),
      throwsA(isA<CouponException>()),
    );

    await designer.deleteCoupon('aarna-couture-c20');
    await expectLater(
      wallet.unlockCoupon('aarna-couture-c20'),
      throwsA(isA<CouponException>()),
    );
  });

  test('the server rejects bad terms', () async {
    Future<void> bad(CouponDraft d) =>
        expectLater(designer.createCoupon(d), throwsArgumentError);
    await bad(
      CouponDraft(
        discountPercent: 0,
        minOrder: 0,
        costCoins: 10,
        validUntil: inMonth,
      ),
    );
    await bad(
      CouponDraft(
        discountPercent: 95,
        minOrder: 0,
        costCoins: 10,
        validUntil: inMonth,
      ),
    );
    await bad(
      CouponDraft(
        discountPercent: 10,
        minOrder: 0,
        costCoins: 0,
        validUntil: inMonth,
      ),
    );
    await bad(
      CouponDraft(
        discountPercent: 10,
        minOrder: 0,
        costCoins: 10,
        validUntil: DateTime.now(),
      ),
    );
  });

  testWidgets('designer creates "20% off over ₹11,999 for 100 coins"', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(402, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    signInFor(AppRoutes.designerCoupons);
    appRouter.go(AppRoutes.designerCoupons);
    await tester.pumpWidget(
      MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
    );
    await _settle(tester);
    expect(find.text('Store Coupons'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Create Coupon'));
    await _settle(tester);
    expect(find.text('Customer preview'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '20');
    await tester.enterText(fields.at(1), '11999');
    await tester.enterText(fields.at(2), '100');
    await tester.pump();
    // The preview follows the typing.
    expect(find.text('20% OFF'), findsOneWidget);
    expect(find.textContaining('Min. order ₹11,999'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Create Coupon'));
    await _settle(tester);
    expect(find.text('Store Coupons'), findsOneWidget);
    expect(find.text('Coupon created'), findsOneWidget);
    expect(find.text('Min. order ₹11,999'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
