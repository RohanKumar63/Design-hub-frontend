import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_accounts.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/features/designer/auth/presentation/screens/designer_login_screen.dart';
import 'package:design_hub/features/designer/bookings/presentation/screens/booking_history_screen.dart';
import 'package:design_hub/features/designer/dashboard/presentation/screens/designer_dashboard_screen.dart';
import 'package:design_hub/features/designer/portfolio/presentation/screens/my_portfolio_screen.dart';
import 'package:design_hub/features/designer/profile/presentation/screens/my_profile_screen.dart';
import 'package:design_hub/features/designer/services/presentation/screens/manage_services_screen.dart';
import 'package:design_hub/features/designer/shell/presentation/widgets/designer_bottom_nav.dart';
import 'package:design_hub/features/reels/presentation/screens/reels_screen.dart';
import 'package:design_hub/features/user/auth/presentation/screens/login_screen.dart';
import 'package:design_hub/features/user/auth/presentation/screens/profile_setup_screen.dart';
import 'package:design_hub/features/user/auth/presentation/screens/signup_otp_screen.dart';
import 'package:design_hub/features/user/auth/presentation/screens/signup_screen.dart';
import 'package:design_hub/features/user/bookings/presentation/screens/bookings_screen.dart';
import 'package:design_hub/features/user/designer_profile/presentation/screens/designer_profile_screen.dart';
import 'package:design_hub/features/user/discovery/presentation/screens/user_home_screen.dart';
import 'package:design_hub/features/user/feed/presentation/screens/user_feed_screen.dart';
import 'package:design_hub/features/user/profile/presentation/screens/profile_screen.dart';
import 'package:design_hub/features/user/shell/presentation/widgets/user_bottom_nav.dart';

import 'support/test_session.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.pumpAndSettle();
}

/// Opens [location] in the real app; signed out when [signedIn] is false.
Future<void> _open(
  WidgetTester tester,
  String location, {
  bool signedIn = true,
}) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  signedIn ? signInFor(location) : Session.signOut();
  appRouter.go(location);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await _settle(tester);
}

Future<void> _submit(WidgetTester tester, String button) async {
  final target = find.text(button).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await _settle(tester);
}

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });
  setUp(() => Services.instance = Services.mock());

  group('user login form', () {
    testWidgets('empty fields show both errors and do not sign in', (
      tester,
    ) async {
      await _open(tester, AppRoutes.login, signedIn: false);
      await _submit(tester, 'Log In');
      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(find.text('Enter your password'), findsWidgets);
      expect(Session.isSignedIn, isFalse);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('an invalid email is refused before the server is asked', (
      tester,
    ) async {
      await _open(tester, AppRoutes.login, signedIn: false);
      await tester.enterText(find.byType(TextField).at(0), 'not-an-email');
      await tester.enterText(find.byType(TextField).at(1), 'User@1234');
      await _submit(tester, 'Log In');
      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(Session.isSignedIn, isFalse);
    });

    testWidgets('wrong password is rejected; the test account signs in', (
      tester,
    ) async {
      final me = MockAccounts.user;
      await _open(tester, AppRoutes.login, signedIn: false);
      await tester.enterText(find.byType(TextField).at(0), me.email);
      await tester.enterText(find.byType(TextField).at(1), 'wrong-password');
      await _submit(tester, 'Log In');
      expect(find.text('Incorrect email or password.'), findsOneWidget);
      expect(Session.isSignedIn, isFalse);

      await tester.enterText(find.byType(TextField).at(1), me.password);
      await _submit(tester, 'Log In');
      expect(Session.user?.id, me.user.id);
      expect(find.byType(UserHomeScreen), findsOneWidget);
    });
  });

  group('user sign-up form', () {
    Future<void> fill(
      WidgetTester tester, {
      String name = '',
      String email = '',
      String password = '',
      String confirm = '',
    }) async {
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), name);
      await tester.enterText(fields.at(1), email);
      await tester.enterText(fields.at(2), password);
      await tester.enterText(fields.at(3), confirm);
    }

    testWidgets('each missing or invalid field is reported in turn', (
      tester,
    ) async {
      await _open(tester, AppRoutes.signup, signedIn: false);

      await _submit(tester, 'Sign Up');
      expect(find.text('Enter your full name'), findsOneWidget);

      await fill(tester, name: 'Test Person', email: 'bad@');
      await _submit(tester, 'Sign Up');
      expect(find.text('Enter a valid email address'), findsOneWidget);

      await fill(
        tester,
        name: 'Test Person',
        email: 'new.person@example.com',
        password: 'short',
        confirm: 'short',
      );
      await _submit(tester, 'Sign Up');
      expect(
        find.text('Password must be at least 8 characters'),
        findsOneWidget,
      );

      await fill(
        tester,
        name: 'Test Person',
        email: 'new.person@example.com',
        password: 'onlyletters',
        confirm: 'onlyletters',
      );
      await _submit(tester, 'Sign Up');
      expect(
        find.text('Password needs at least one letter and one number'),
        findsOneWidget,
      );

      await fill(
        tester,
        name: 'Test Person',
        email: 'new.person@example.com',
        password: 'Longer@123',
        confirm: 'Longer@124',
      );
      await _submit(tester, 'Sign Up');
      expect(find.text('Passwords do not match'), findsOneWidget);
      expect(find.byType(SignupScreen), findsOneWidget);
      expect(Session.isSignedIn, isFalse);
    });

    testWidgets('a taken email is refused; a new one goes to profile setup', (
      tester,
    ) async {
      await _open(tester, AppRoutes.signup, signedIn: false);
      await fill(
        tester,
        name: 'Test Person',
        email: MockAccounts.user.email,
        password: 'Longer@123',
        confirm: 'Longer@123',
      );
      await _submit(tester, 'Sign Up');
      expect(
        find.text('An account with this email already exists.'),
        findsOneWidget,
      );
      expect(find.byType(SignupScreen), findsOneWidget);

      await fill(
        tester,
        name: 'Test Person',
        email: 'brand.new.${DateTime.now().microsecondsSinceEpoch}@example.com',
        password: 'Longer@123',
        confirm: 'Longer@123',
      );
      await _submit(tester, 'Sign Up');
      // Not signed in until the emailed code is entered.
      expect(find.byType(SignupOtpScreen), findsOneWidget);
      expect(Session.isSignedIn, isFalse);
      await tester.enterText(find.byType(TextField), '000000');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.textContaining('That code is incorrect'), findsOneWidget);
      expect(Session.isSignedIn, isFalse);
      // Test mode: the hint fills a code the mock accepts and submits it.
      await tester.ensureVisible(find.bySemanticsLabel('Use test code'));
      await tester.tap(find.bySemanticsLabel('Use test code'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileSetupScreen), findsOneWidget);
      expect(Session.fullName, 'Test Person');
    });
  });

  group('navigation', () {
    testWidgets('user bottom bar opens each tab', (tester) async {
      await _open(tester, AppRoutes.home);
      // The raised Reels button has no text, only a label.
      Finder tab(String label) => label == 'Reels'
          ? find.bySemanticsLabel('Reels')
          : find.descendant(
              of: find.byType(UserBottomNav),
              matching: find.text(label),
            );
      for (final (label, page) in [
        ('Feed', UserFeedScreen),
        ('Bookings', BookingsScreen),
        ('Profile', ProfileScreen),
        ('Home', UserHomeScreen),
        ('Reels', ReelsScreen),
      ]) {
        await tester.tap(tab(label).first);
        await _settle(tester);
        expect(find.byType(page), findsOneWidget, reason: label);
        expect(tester.takeException(), isNull, reason: label);
      }
      // Reels is full screen; its Back returns Home with the bar.
      expect(find.byType(UserBottomNav), findsNothing);
      await tester.tap(
        find.descendant(
          of: find.byType(ReelsScreen),
          matching: find.byTooltip('Back'),
        ),
      );
      await _settle(tester);
      expect(find.byType(UserHomeScreen), findsOneWidget);
      expect(find.byType(UserBottomNav), findsOneWidget);
    });

    testWidgets('system back on the Reels tab goes Home', (tester) async {
      await _open(tester, AppRoutes.reels);
      expect(find.byType(UserBottomNav), findsNothing);
      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(find.byType(UserHomeScreen), findsOneWidget);
      expect(find.byType(UserBottomNav), findsOneWidget);
    });

    testWidgets('designer bottom bar opens each tab', (tester) async {
      await _open(tester, AppRoutes.designerHome);
      Finder tab(String label) => find.descendant(
        of: find.byType(DesignerBottomNav),
        matching: find.text(label),
      );
      for (final (label, page) in [
        ('Bookings', BookingHistoryScreen),
        ('New Arrivals', ManageServicesScreen),
        ('Collection', MyPortfolioScreen),
        ('Profile', MyProfileScreen),
        ('Home', DesignerDashboardScreen),
      ]) {
        await tester.tap(tab(label).first);
        await _settle(tester);
        expect(find.byType(page), findsOneWidget, reason: label);
        expect(tester.takeException(), isNull, reason: label);
      }
    });

    testWidgets('user logout asks first, then returns to login', (
      tester,
    ) async {
      await _open(tester, AppRoutes.profile);
      final logout = find.text('Logout');
      await tester.scrollUntilVisible(
        logout,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      // Clear the floating nav bar: scroll on to the end of the list.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(logout);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stay'));
      await tester.pumpAndSettle();
      expect(Session.isSignedIn, isTrue);

      await tester.tap(logout);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await _settle(tester);
      expect(Session.isSignedIn, isFalse);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('designer logout returns to the designer login', (
      tester,
    ) async {
      await _open(tester, AppRoutes.designerAccount);
      final logout = find.text('Log Out');
      // The page's main list (inside pull-to-refresh); the page has other
      // scrollables, and the row is built only once scrolled near.
      final list = find
          .descendant(
            of: find.byType(RefreshIndicator),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(logout, 200, scrollable: list);
      // Clear the floating nav bar: scroll on to the end of the list.
      await tester.drag(list, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(logout);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await _settle(tester);
      expect(Session.isSignedIn, isFalse);
      expect(find.byType(DesignerLoginScreen), findsOneWidget);
    });

    testWidgets('a store page has no bottom bar; Back brings it back', (
      tester,
    ) async {
      await _open(tester, AppRoutes.home);
      expect(find.byType(UserBottomNav), findsOneWidget);

      appRouter.push(AppRoutes.designerProfile('aarna-couture'));
      await _settle(tester);
      expect(find.byType(DesignerProfileScreen), findsOneWidget);
      expect(find.byType(UserBottomNav).hitTestable(), findsNothing);

      appRouter.pop();
      await _settle(tester);
      expect(find.byType(UserHomeScreen), findsOneWidget);
      expect(find.byType(UserBottomNav).hitTestable(), findsOneWidget);

      // Same from the Reels tab's "View Store".
      appRouter.go(AppRoutes.reels);
      await _settle(tester);
      appRouter.push('/reels/designer/aarna-couture');
      await _settle(tester);
      expect(find.byType(DesignerProfileScreen), findsOneWidget);
      expect(find.byType(UserBottomNav).hitTestable(), findsNothing);
    });

    testWidgets('signed out, a protected page sends you to login', (
      tester,
    ) async {
      await _open(tester, AppRoutes.bookings, signedIn: false);
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });
}
