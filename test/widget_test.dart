import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/features/user/auth/presentation/screens/account_created_screen.dart';
import 'package:design_hub/features/user/discovery/data/mock_discovery_repository.dart';
import 'package:design_hub/features/user/discovery/presentation/screens/user_search_screen.dart';
import 'package:design_hub/features/designer/auth/data/mock_designer_auth_repository.dart';
import 'package:design_hub/features/designer/auth/domain/designer_auth_repository.dart';
import 'package:design_hub/features/designer/auth/presentation/screens/designer_login_screen.dart';
import 'package:design_hub/features/designer/auth/presentation/screens/designer_signup_screen.dart';
import 'package:design_hub/features/designer/auth/presentation/screens/verification_screen.dart';
import 'package:design_hub/features/designer/store_setup/presentation/screens/store_basic_info_screen.dart';
import 'package:design_hub/features/designer/store_setup/presentation/screens/store_services_screen.dart';
import 'package:design_hub/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:design_hub/features/user/auth/presentation/screens/login_screen.dart';
import 'package:design_hub/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:design_hub/features/auth/presentation/screens/verify_otp_screen.dart';
import 'package:design_hub/features/user/auth/presentation/screens/profile_setup_screen.dart';
import 'package:design_hub/features/auth/presentation/screens/role_selection_screen.dart';
import 'package:design_hub/features/user/auth/presentation/screens/signup_screen.dart';
import 'package:design_hub/features/auth/presentation/screens/welcome_screen.dart';

import 'support/test_session.dart';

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

  final screens = <String, Widget>{
    'welcome': const WelcomeScreen(),
    'role': const RoleSelectionScreen(),
    'login': const LoginScreen(),
    'signup': const SignupScreen(),
    'profile': const ProfileSetupScreen(
      args: ProfileSetupArgs(name: 'Rohan Kumar', email: 'rohan@gmail.com'),
    ),
    'success': const AccountCreatedScreen(name: 'Rohan'),
    'designer login': const DesignerLoginScreen(),
    'designer signup': const DesignerSignupScreen(),
    'verification review': const VerificationScreen(),
    'verification approved': const VerificationScreen(
      repository: MockDesignerAuthRepository(
        status: VerificationStatus.approved,
      ),
    ),
    'store basic': const StoreBasicInfoScreen(),
    'store services': const StoreServicesScreen(),
    'forgot': const ForgotPasswordScreen(),
    'otp': const VerifyOtpScreen(email: 'rohan@gmail.com'),
    'reset': const ResetPasswordScreen(
      args: ResetPasswordArgs(email: 'a@b.co', otp: '123456'),
    ),
  };

  screens.forEach((name, screen) {
    testWidgets('$name screen renders', (tester) async {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(theme: buildAppTheme(), home: screen),
      );
      await tester.runAsync(() async {
        for (final f in [
          ...Directory('assets/images').listSync(),
          ...Directory('assets/mock').listSync(),
        ].whereType<File>()) {
          final element = tester.element(find.byType(Scaffold).first);
          await precacheImage(
            AssetImage(f.path.replaceAll(Platform.pathSeparator, '/')),
            element,
          );
        }
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Let timers (OTP countdown) finish so the test can end cleanly.
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('user home renders inside the shared bottom nav', (tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    signInFor('/home');
    appRouter.go('/home');
    await tester.pumpWidget(
      MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
    );
    await tester.runAsync(() async {
      final element = tester.element(find.byType(Scaffold).first);
      for (final f in [
        ...Directory('assets/images').listSync(),
        ...Directory('assets/mock').listSync(),
      ].whereType<File>()) {
        await precacheImage(
          AssetImage(f.path.replaceAll(Platform.pathSeparator, '/')),
          element,
        );
      }
    });
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Hi Rohan,'), findsOneWidget);
    expect(find.text('Bookings'), findsOneWidget);
    await tester.tap(find.text('Bookings'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('My Bookings'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget); // nav still visible
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(Session.fullName), findsOneWidget);
  });

  testWidgets('home search bar opens the search screen', (tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    signInFor('/home');
    appRouter.go('/home');
    await tester.pumpWidget(
      MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(UserSearchScreen), findsOneWidget);
    expect(find.text('Popular Searches'), findsOneWidget);
    expect(
      find.text('Designers (${MockBackend.designers.length} results)'),
      findsOneWidget,
    );
    expect(find.text('Home'), findsOneWidget); // nav still visible
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Hi Rohan,'), findsOneWidget);
  });

  testWidgets('search → results → designer profile → reels', (tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    signInFor('/home/search');
    appRouter.go('/home/search');
    await tester.pumpWidget(
      MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    // A popular search fills the field and searches on the same page; the
    // mock backend really matches "Bridal" against names, tags, categories
    // and services.
    final hits = (await tester.runAsync(
      () => const MockDiscoveryRepository().searchDesigners(
        query: 'Bridal',
        city: '',
      ),
    ))!;
    final nearest = MockBackend.designer(hits.first.id)!;
    // The first "Bridal" is the popular search; cards show it as a tag too.
    await tester.tap(find.text('Bridal').first);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Designers (${hits.length} results)'), findsOneWidget);
    expect(find.text(nearest.name), findsOneWidget);

    // Card opens THAT designer's own store, not a shared one.
    await tester.tap(find.text(nearest.name));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(nearest.name), findsOneWidget);
    expect(find.textContaining(nearest.area), findsWidgets);
    expect(find.text('Store Information'), findsOneWidget);
    expect(find.text('Get Directions'), findsOneWidget);

    final wasFollowing = MockBackend.initialFollowing.contains(nearest.id);
    await tester.tap(find.text(wasFollowing ? 'Following' : 'Follow'));
    await tester.pump();
    expect(find.text(wasFollowing ? 'Follow' : 'Following'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));

    // Reels tab: chips filter the grid; footer becomes one wide button.
    await tester.tap(find.text('Reels'));
    await tester.pumpAndSettle();
    expect(find.text('Store Information'), findsNothing);
    expect(find.text('Get Directions'), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp(r' views$')),
      findsNWidgets(nearest.reels.length),
    );
    final tag = nearest.reels.first.tag;
    await tester.tap(find.widgetWithText(GestureDetector, tag).last);
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp(r' views$')),
      findsNWidgets(nearest.reels.where((r) => r.tag == tag).length),
    );
    expect(tester.takeException(), isNull);
  });
}
