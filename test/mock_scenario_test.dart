import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/core/mock/fake_delay.dart';
import 'package:design_hub/core/mock/mock_accounts.dart';
import 'package:design_hub/core/mock/mock_scenario.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/auth/domain/auth_repository.dart';
import 'package:design_hub/features/designer/notifications/presentation/screens/designer_notifications_screen.dart';
import 'package:design_hub/features/designer/portfolio/presentation/screens/my_portfolio_screen.dart';
import 'package:design_hub/features/reels/domain/reel.dart';
import 'package:design_hub/features/reels/presentation/screens/reels_screen.dart';
import 'package:design_hub/features/user/bookings/presentation/screens/bookings_screen.dart';
import 'package:design_hub/features/user/discovery/presentation/screens/user_home_screen.dart';

Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: screen)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });
  tearDown(() {
    MockScenario.current = MockScenario.normal;
    Services.instance = Services.mock();
  });

  test('scenario names; anything else is normal', () {
    expect(MockScenario.parse('slow'), MockScenario.slow);
    expect(MockScenario.parse(' ERROR '), MockScenario.error);
    expect(MockScenario.parse('empty'), MockScenario.empty);
    expect(MockScenario.parse(''), MockScenario.normal);
    expect(MockScenario.parse(null), MockScenario.normal);
    expect(MockScenario.parse('nope'), MockScenario.normal);
  });

  testWidgets('slow: every mock call takes the slow delay', (tester) async {
    MockScenario.current = MockScenario.slow;
    var done = false;
    fakeDelay(10).then((_) => done = true);
    await tester.pump(const Duration(seconds: 1));
    expect(done, isFalse);
    await tester.pump(MockScenario.slowDelay);
    expect(done, isTrue);
  });

  test('error: data fails, but the test logins still work', () async {
    final services = Services.mock(scenario: MockScenario.error);
    expect(services.discovery.loadHomeFeed(city: 'Bangalore'), throwsException);
    expect(services.bookings.loadBookings(), throwsException);
    expect(services.designerBookings.loadBookings(), throwsException);

    final me = MockAccounts.user;
    final user = await services.auth.login(
      email: me.email,
      password: me.password,
      role: UserRole.user,
    );
    expect(user.id, me.user.id);
    expect(
      services.auth.login(
        email: me.email,
        password: 'wrong-password',
        role: UserRole.user,
      ),
      throwsA(isA<AuthException>()),
    );
  });

  test('empty: lists come back empty', () async {
    final services = Services.mock(scenario: MockScenario.empty);
    Session.signIn(MockAccounts.designer.user);
    expect((await services.discovery.loadHomeFeed(city: '')).isEmpty, isTrue);
    expect(await services.bookings.loadBookings(), isEmpty);
    expect((await services.reels.loadReels(const AllReels())).reels, isEmpty);
    expect(await services.designerBookings.loadBookings(), isEmpty);
    expect(await services.designerServices.loadServices(), isEmpty);
    expect(await services.designerPortfolio.loadCategories(), isEmpty);
  });

  testWidgets('error scenario shows error states with Retry', (tester) async {
    Session.signIn(MockAccounts.user.user);
    Services.instance = Services.mock(scenario: MockScenario.error);
    await _pump(tester, const UserHomeScreen());
    expect(
      find.textContaining('Could not load designers near you.'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _pump(tester, const BookingsScreen());
    expect(
      find.textContaining('Could not load your bookings.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty scenario shows empty states, not errors', (tester) async {
    Session.signIn(MockAccounts.user.user);
    Services.instance = Services.mock(scenario: MockScenario.empty);
    await _pump(tester, const BookingsScreen());
    expect(find.text('No upcoming bookings'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _pump(tester, const ReelsScreen(scope: AllReels()));
    expect(find.text('No reels yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    Session.signIn(MockAccounts.designer.user);
    Services.instance = Services.mock(scenario: MockScenario.empty);
    await _pump(tester, const MyPortfolioScreen());
    expect(find.textContaining('Could not load your collection.'), findsNothing);
    expect(tester.takeException(), isNull);

    await _pump(tester, const DesignerNotificationsScreen());
    expect(find.text("You're all caught up."), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
