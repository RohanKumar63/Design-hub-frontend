import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/features/user/notifications/data/mock_user_notification_repository.dart';
import 'package:design_hub/features/user/notifications/presentation/user_notification_center.dart';

import 'support/test_session.dart';

Future<void> _open(WidgetTester tester, String route) async {
  tester.view.physicalSize = const Size(402, 1600);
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

  test('center: unread count, mark one, mark all', () async {
    final center = UserNotificationCenter(MockUserNotificationRepository());
    await center.refresh();
    expect(center.items, isNotEmpty);
    final unread = center.unreadCount;
    expect(unread, greaterThan(0));
    final first = center.items.firstWhere((n) => !n.read);
    await center.markRead(first.id);
    expect(center.unreadCount, unread - 1);
    expect(await center.markAllRead(), isTrue);
    expect(center.unreadCount, 0);
    // The "server" remembers.
    await center.refresh();
    expect(center.unreadCount, 0);
  });

  testWidgets('page: groups, filters, mark all as read', (tester) async {
    await _open(tester, AppRoutes.userNotifications);
    expect(find.text('Notifications'), findsOneWidget);
    // The newest items are under "Today" and / or "Yesterday", depending
    // on the time of day.
    expect(find.textContaining(RegExp(r'^(Today|Yesterday)$')), findsWidgets);
    expect(find.text('Upcoming appointment'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Rewards'));
    await tester.pump();
    expect(find.text('Upcoming appointment'), findsNothing);
    expect(find.text('Earn coins with every like'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('All'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Mark all as read'));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(Services.instance.userNotifications.unreadCount, 0);
    expect(find.bySemanticsLabel(RegExp('^Unread')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a booking notification opens that booking', (tester) async {
    await _open(tester, AppRoutes.userNotifications);
    await tester.tap(find.text('Upcoming appointment'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('Booking Details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Home bell opens Notifications', (tester) async {
    await _open(tester, AppRoutes.home);
    await tester.tap(find.bySemanticsLabel(RegExp('^Notifications')).first);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('Mark all as read'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
