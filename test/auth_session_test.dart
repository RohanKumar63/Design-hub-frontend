import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/router/auth_guard.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/config/auth_config.dart';
import 'package:design_hub/core/mock/mock_accounts.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/auth/data/mock_auth_repository.dart';
import 'package:design_hub/features/auth/domain/auth_repository.dart';
import 'package:design_hub/features/designer/dashboard/data/mock_designer_dashboard_repository.dart';
import 'package:design_hub/features/designer/profile/data/mock_designer_profile_repository.dart';
import 'package:design_hub/features/designer/shell/data/mock_designer_account_repository.dart';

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

/// Opens [location] WITHOUT signing in (the guard decides).
Future<void> _open(WidgetTester tester, String location) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  appRouter.go(location);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await _settle(tester);
}

String get _path => appRouter.routerDelegate.currentConfiguration.uri.path;

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });
  setUp(() {
    Session.signOut();
    MockBackend.resetContent();
    MockDesignerProfileRepository.reset();
    Services.instance = Services.mock();
  });

  group('mock login accepts only the test accounts', () {
    const auth = MockAuthRepository();

    test('user and designer accounts sign in to their own side', () async {
      final user = await auth.login(
        email: 'USER@designhub.test',
        password: MockAccounts.user.password,
        role: UserRole.user,
      );
      expect(user.role, UserRole.user);
      final designer = await auth.login(
        email: MockAccounts.designer.email,
        password: MockAccounts.designer.password,
        role: UserRole.designer,
      );
      expect(designer.designerId, MockBackend.signedInDesignerId);
    });

    test('wrong password and wrong side are refused', () async {
      expect(
        auth.login(
          email: MockAccounts.user.email,
          password: 'wrong',
          role: UserRole.user,
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            'Incorrect email or password.',
          ),
        ),
      );
      expect(
        auth.login(
          email: MockAccounts.user.email,
          password: MockAccounts.user.password,
          role: UserRole.designer,
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('sign-up refuses a taken email', () async {
      expect(
        auth.registerUser(
          fullName: 'X',
          email: MockAccounts.user.email,
          password: 'Secret@123',
        ),
        throwsA(isA<AuthException>()),
      );
      final challenge = await auth.registerUser(
        fullName: 'Meera Rao',
        email: 'Meera@Example.com',
        password: 'Secret@123',
      );
      expect(challenge.email, 'meera@example.com');
      final created = await auth.verifySignupOtp(
        email: challenge.email,
        otp: '123456',
      );
      expect(created.firstName, 'Meera');
    });
  });

  group('sign-up email code', () {
    const auth = MockAuthRepository();
    const email = 'otp.person@example.com';

    setUp(() {
      MockAuthRepository.reset();
      MockAuthRepository.clock = DateTime.now;
    });
    tearDown(() => MockAuthRepository.clock = DateTime.now);

    Future<void> start() => auth.registerUser(
      fullName: 'Otp Person',
      email: email,
      password: 'Secret@123',
    );

    test('a code is needed: no pending sign-up, no account', () async {
      await expectLater(
        auth.verifySignupOtp(email: email, otp: '123456'),
        throwsA(
          isA<OtpException>().having((e) => e.mustRestart, 'restart', true),
        ),
      );
    });

    test('wrong codes count down, then the sign-up is discarded', () async {
      await start();
      for (var left = AuthConfig.otpMaxAttempts - 1; left > 0; left--) {
        await expectLater(
          auth.verifySignupOtp(email: email, otp: '000000'),
          throwsA(
            isA<OtpException>()
                .having((e) => e.attemptsLeft, 'left', left)
                .having((e) => e.mustRestart, 'restart', false),
          ),
        );
      }
      await expectLater(
        auth.verifySignupOtp(email: email, otp: '000000'),
        throwsA(
          isA<OtpException>().having((e) => e.mustRestart, 'restart', true),
        ),
      );
      // Locked out: even a right code no longer works.
      await expectLater(
        auth.verifySignupOtp(email: email, otp: '123456'),
        throwsA(isA<OtpException>()),
      );
    });

    test('an expired code is refused; a new one works', () async {
      final start0 = DateTime(2026, 1, 1, 10);
      MockAuthRepository.clock = () => start0;
      await start();
      MockAuthRepository.clock = () =>
          start0.add(AuthConfig.otpValidFor + const Duration(seconds: 1));
      await expectLater(
        auth.verifySignupOtp(email: email, otp: '123456'),
        throwsA(isA<OtpException>()),
      );
      final again = await auth.resendSignupOtp(email);
      expect(again.resendsLeft, AuthConfig.otpMaxResends - 1);
      final user = await auth.verifySignupOtp(email: email, otp: '123456');
      expect(user.email, email);
    });

    test('resends are limited', () async {
      await start();
      for (var i = 0; i < AuthConfig.otpMaxResends; i++) {
        await auth.resendSignupOtp(email);
      }
      await expectLater(
        auth.resendSignupOtp(email),
        throwsA(isA<OtpException>()),
      );
    });
  });

  group('route guard', () {
    test('signed out → the right login', () {
      expect(authRedirect(AppRoutes.home), AppRoutes.login);
      expect(authRedirect(AppRoutes.designerHome), AppRoutes.designerLogin);
      expect(authRedirect(AppRoutes.login), isNull);
      expect(authRedirect(AppRoutes.storeBasicInfo), isNull);
    });

    test('each role stays on its own side', () {
      Session.signIn(MockAccounts.user.user);
      expect(authRedirect(AppRoutes.home), isNull);
      expect(authRedirect(AppRoutes.designerHome), AppRoutes.home);

      Session.signIn(MockAccounts.designer.user);
      expect(authRedirect(AppRoutes.designerHome), isNull);
      expect(authRedirect(AppRoutes.home), AppRoutes.designerHome);
      // Shared pages (own posts / reels / portfolio) are fine.
      expect(authRedirect(AppRoutes.designerPosts('aarna-couture')), isNull);
    });
  });

  group('one designer everywhere', () {
    setUp(() => Session.signIn(MockAccounts.designer.user));

    test('header, profile and dashboard show the same designer', () async {
      final store = MockBackend.designer(MockBackend.signedInDesignerId)!;
      final account = await const MockDesignerAccountRepository().loadAccount();
      final profile = await const MockDesignerProfileRepository().loadProfile();
      final dashboard = await const MockDesignerDashboardRepository()
          .loadDashboard();
      expect(account.name, MockAccounts.designer.user.fullName);
      expect(account.storeId, store.id);
      expect(profile.fullName, account.name);
      expect(profile.displayName, store.name);
      expect(profile.email, MockAccounts.designer.email);
      expect(dashboard.store.name, store.name);
    });

    test('saving My Profile renames the store for customers', () async {
      const repo = MockDesignerProfileRepository();
      final profile = await repo.loadProfile();
      await repo.saveProfile(profile.copyWith(displayName: 'Aarna Atelier'));
      expect(
        MockBackend.designer(MockBackend.signedInDesignerId)!.name,
        'Aarna Atelier',
      );
      final dashboard = await const MockDesignerDashboardRepository()
          .loadDashboard();
      expect(dashboard.store.name, 'Aarna Atelier');
    });
  });

  group('screens', () {
    testWidgets('signed-out deep link lands on the designer login', (
      tester,
    ) async {
      await _open(tester, AppRoutes.designerHome);
      expect(_path, AppRoutes.designerLogin);
      expect(find.text('Designer Login'), findsOneWidget);
    });

    testWidgets('user: test account → home greets that user', (tester) async {
      await _open(tester, AppRoutes.login);
      await tester.tap(find.text('Log In'));
      await tester.pump();
      expect(find.text('Enter a valid email address'), findsOneWidget);

      await tester.ensureVisible(
        find.bySemanticsLabel(RegExp('^Use test account')),
      );
      await tester.tap(find.bySemanticsLabel(RegExp('^Use test account')));
      await tester.pump();
      await tester.ensureVisible(find.text('Log In'));
      await tester.tap(find.text('Log In'));
      await _settle(tester);
      expect(Session.user?.email, MockAccounts.user.email);
      expect(_path, AppRoutes.home);
      expect(find.text(MockAccounts.user.user.city), findsOneWidget);
    });

    testWidgets('designer: test account → dashboard of their store', (
      tester,
    ) async {
      await _open(tester, AppRoutes.designerLogin);
      await tester.ensureVisible(
        find.bySemanticsLabel(RegExp('^Use test account')),
      );
      await tester.tap(find.bySemanticsLabel(RegExp('^Use test account')));
      await tester.pump();
      await tester.ensureVisible(find.text('Log In'));
      await tester.tap(find.text('Log In'));
      await _settle(tester);
      expect(_path, AppRoutes.designerHome);
      // The dashboard greets that designer by first name.
      expect(
        find.text('Hi ${MockAccounts.designer.user.firstName},'),
        findsOneWidget,
      );
    });

    testWidgets('designer login refuses the customer account', (tester) async {
      await _open(tester, AppRoutes.designerLogin);
      await tester.enterText(
        find.byType(TextField).first,
        MockAccounts.user.email,
      );
      await tester.enterText(
        find.byType(TextField).last,
        MockAccounts.user.password,
      );
      await tester.ensureVisible(find.text('Log In'));
      await tester.tap(find.text('Log In'));
      await _settle(tester);
      expect(
        find.text('This is a customer account. Use the customer login.'),
        findsOneWidget,
      );
      expect(Session.isSignedIn, isFalse);
    });
  });
}
