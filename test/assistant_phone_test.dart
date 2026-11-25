import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/features/designer/profile/data/mock_designer_profile_repository.dart';
import 'package:design_hub/features/user/bookings/data/mock_booking_repository.dart';
import 'package:design_hub/features/user/designer_profile/data/mock_designer_repository.dart';

import 'support/test_session.dart';

void main() {
  setUp(() {
    MockBackend.resetContent();
    MockDesignerProfileRepository.reset();
    Services.instance = Services.mock();
  });

  test(
    'the assistant number saved on Edit Profile reaches customers',
    () async {
      const profiles = MockDesignerProfileRepository();
      final p = await profiles.loadProfile();
      expect(p.assistantPhone, '+91 98450 22110');

      await profiles.saveProfile(p.copyWith(assistantPhone: '+91 90000 12345'));
      final store = await const MockDesignerRepository().loadProfile(
        'aarna-couture',
      );
      expect(store.assistantPhone, '+91 90000 12345');

      // Optional: clearing it hides it.
      await profiles.saveProfile(p.copyWith(assistantPhone: ''));
      final again = await const MockDesignerRepository().loadProfile(
        'aarna-couture',
      );
      expect(again.assistantPhone, isNull);
    },
  );

  test('bookings carry the store assistant number when set', () async {
    const bookings = MockBookingRepository();
    expect((await bookings.loadBooking('b1'))!.assistantPhone, isNotNull);
    expect((await bookings.loadBooking('b2'))!.assistantPhone, isNull);
  });

  testWidgets('booking details show Store Assistance with Call', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(402, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final route = AppRoutes.userBooking('b1');
    signInFor(route);
    appRouter.go(route);
    await tester.pumpWidget(
      MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('Store Assistance'), findsOneWidget);
    expect(find.text('+91 98111 40221'), findsOneWidget);
    expect(find.text('Call'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
