import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flaunze/app/di/services.dart';
import 'package:flaunze/app/router/app_router.dart';
import 'package:flaunze/app/router/app_routes.dart';
import 'package:flaunze/app/theme/app_theme.dart';
import 'package:flaunze/core/config/app_features.dart';
import 'package:flaunze/core/mock/mock_backend.dart';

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
    AppFeatures.instance.debugSet(const FeatureFlags());
  });

  // Other tests expect booking on (flutter_test_config.dart).
  tearDown(() {
    MockAppConfigRepository.booking = true;
    AppFeatures.instance.debugSet(const FeatureFlags(booking: true));
  });

  group('the switch', () {
    test('reads the backend and keeps the answer for offline starts', () async {
      SharedPreferences.setMockInitialValues({});
      MockAppConfigRepository.booking = true;
      await AppFeatures.instance.refresh(const MockAppConfigRepository());
      expect(AppFeatures.instance.booking, isTrue);

      // Next start, before the backend answers: the saved value.
      AppFeatures.instance.debugSet(const FeatureFlags());
      await AppFeatures.instance.restore();
      expect(AppFeatures.instance.booking, isTrue);
    });

    test('a failed request keeps the current values', () async {
      AppFeatures.instance.debugSet(const FeatureFlags(booking: true));
      await AppFeatures.instance.refresh(
        const MockAppConfigRepository(simulateError: true),
      );
      expect(AppFeatures.instance.booking, isTrue);
    });

    test('unknown or missing keys stay off', () {
      expect(FeatureFlags.fromJson(const {}).booking, isFalse);
      expect(FeatureFlags.fromJson(const {'booking': 'yes'}).booking, isFalse);
      expect(FeatureFlags.fromJson(const {'booking': true}).booking, isTrue);
    });
  });

  testWidgets('booking off: no Book Appointment, no Bookings tab', (
    tester,
  ) async {
    // Bottom bar: Coins in the Bookings slot.
    await _open(tester, AppRoutes.home);
    expect(find.text('Bookings'), findsNothing);
    expect(find.text('Coins'), findsOneWidget);

    await _open(tester, AppRoutes.designerProfile('aarna-couture'));
    expect(find.text('Book Appointment'), findsNothing);
    expect(find.text('Get Directions'), findsOneWidget);

    // Turned on in the backend: shows without restarting.
    AppFeatures.instance.debugSet(const FeatureFlags(booking: true));
    await tester.pump();
    expect(find.text('Book Appointment'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('booking off: booking pages go back to Home', (tester) async {
    await _open(tester, AppRoutes.bookAppointment('aarna-couture'));
    expect(
      appRouter.routerDelegate.currentConfiguration.uri.path,
      AppRoutes.home,
    );
    await _open(tester, AppRoutes.bookings);
    expect(
      appRouter.routerDelegate.currentConfiguration.uri.path,
      AppRoutes.home,
    );
  });

  testWidgets('booking off: designer has no Bookings tab or sections', (
    tester,
  ) async {
    await _open(tester, AppRoutes.designerHome);
    expect(find.text('Bookings'), findsNothing);
    expect(find.text('Upcoming Bookings'), findsNothing);
    expect(find.text('My\nAvailability'), findsNothing);
    expect(find.text('Collection'), findsOneWidget);

    await _open(tester, AppRoutes.designerBookings);
    expect(
      appRouter.routerDelegate.currentConfiguration.uri.path,
      AppRoutes.designerHome,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'booking off: single-line filters, settings gear redirects cleanly, '
    'booking settings hidden',
    (tester) async {
      await _open(tester, AppRoutes.userNotifications);
      final allCenter = tester.getCenter(find.text('All'));
      final designersCenter = tester.getCenter(find.text('Designers'));
      final rewardsCenter = tester.getCenter(find.text('Rewards'));
      expect(designersCenter.dy, closeTo(allCenter.dy, 1.0));
      expect(rewardsCenter.dy, closeTo(allCenter.dy, 1.0));

      await tester.tap(find.byTooltip('Notification settings'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(tester.takeException(), isNull);
      expect(find.text('Notification Settings'), findsOneWidget);
      expect(find.text('Booking Notifications'), findsNothing);
      expect(find.text('Designer & New Arrival Updates'), findsOneWidget);

      await _open(tester, AppRoutes.designerNotificationSettings);
      expect(find.text('Notification Settings'), findsOneWidget);
      expect(find.text('Booking Confirmations'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
