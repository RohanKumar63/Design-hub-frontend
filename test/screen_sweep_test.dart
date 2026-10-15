import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/mock/mock_scenario.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/widgets/not_found_screen.dart';
import 'package:design_hub/features/designer/bookings/data/mock_designer_booking_repository.dart';
import 'package:design_hub/features/user/account/data/mock_user_account_repository.dart';

import 'support/test_session.dart';

/// Opens every page of the app the way a tester would reach it, on a small
/// phone, a normal phone and a tablet, and with the mock data in its normal,
/// empty and error states. A page passes when it builds, lays out without
/// overflowing and throws nothing, both while loading and once loaded.
/// It is also opened with large system text (1.3× and 1.5×), in landscape
/// and on a landscape tablet, and the main screens are checked against
/// Android's 48 px tap-target and labelled-control guidelines.

const _store = 'aarna-couture';

/// Pages anyone can open.
const _public = [
  '/',
  '/role',
  '/login',
  '/signup',
  '/forgot-password',
  '/designer/login',
  '/designer/signup',
  '/designer/verification',
  '/designer/store-setup/basic-info',
  '/designer/account-deleted',
];

const _user = [
  '/home',
  '/home/search',
  '/home/search/results',
  '/home/location',
  '/home/designer/$_store',
  '/home/designer/$_store?tab=reels',
  '/home/designer/$_store/services',
  '/feed',
  '/reels',
  '/bookings',
  '/profile',
  '/profile/edit',
  '/profile/location',
  '/profile/help',
  '/profile/notifications',
  '/profile/account',
  '/profile/account/password',
  '/book/$_store',
  '/portfolio/$_store',
  '/store/$_store/posts',
  '/store/$_store/reels',
];

const _designer = [
  '/designer/home',
  '/designer/home/notifications',
  '/designer/bookings',
  '/designer/bookings/db1',
  '/designer/bookings/calendar',
  '/designer/bookings/calendar/unavailable',
  '/designer/services',
  '/designer/service/new',
  '/designer/portfolio',
  '/designer/portfolio-category/new',
  '/designer/profile',
  '/designer/profile/edit',
  '/designer/profile/availability',
  '/designer/profile/calendar',
  '/designer/profile/notifications',
  '/designer/profile/password',
  '/designer/profile/delete',
  '/designer/profile/support',
  '/designer/profile/support/faqs',
  '/designer/store',
  '/designer/my-reels',
  '/designer/reels',
  '/designer/content/post/new',
  '/designer/content/reel/new',
];

const _sizes = <String, Size>{
  'small phone': Size(320, 568),
  'phone': Size(402, 874),
  'tablet': Size(800, 1280),
};

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

/// Everything Flutter reported while the page was up (overflow, exceptions).
List<String> _drain(WidgetTester tester) {
  final found = <String>[];
  Object? e;
  while ((e = tester.takeException()) != null) {
    found.add(e.toString().split('\n').first);
  }
  return found;
}

Future<List<String>> _open(
  WidgetTester tester,
  String route,
  Size size, {
  bool signedIn = true,
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  if (signedIn) {
    signInFor(route);
  } else {
    Session.signOut();
  }
  appRouter.go(route);
  await tester.pumpWidget(
    MaterialApp.router(
      key: UniqueKey(),
      theme: buildAppTheme(),
      routerConfig: appRouter,
    ),
  );
  final problems = <String>[];
  // Loading state first, then the loaded page.
  await tester.pump();
  problems.addAll(_drain(tester).map((p) => 'loading: $p'));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  problems.addAll(_drain(tester));
  if (find.byType(NotFoundScreen).evaluate().isNotEmpty) {
    problems.add('no page at this address');
  }
  // Leave the page so its timers and listeners are released.
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 4));
  _drain(tester);
  return problems;
}

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });

  void reset([MockScenario scenario = MockScenario.normal]) {
    MockScenario.current = MockScenario.normal;
    MockBackend.resetContent();
    MockUserAccountRepository.reset();
    Services.instance = Services.mock(scenario: scenario);
  }

  setUp(reset);
  tearDown(reset);

  Future<void> sweep(
    WidgetTester tester,
    List<String> routes,
    Size size, {
    bool signedIn = true,
    double textScale = 1,
  }) async {
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final failures = <String>[];
    for (final route in routes) {
      final problems = await _open(
        tester,
        route,
        size,
        signedIn: signedIn,
        textScale: textScale,
      );
      if (problems.isNotEmpty) {
        failures.add('$route\n    ${problems.toSet().join('\n    ')}');
      }
    }
    expect(failures, isEmpty, reason: '\n${failures.join('\n')}\n');
  }

  for (final MapEntry(key: name, value: size) in _sizes.entries) {
    group('$name (${size.width.toInt()}×${size.height.toInt()})', () {
      testWidgets('sign-in and onboarding pages', (tester) async {
        await sweep(tester, _public, size, signedIn: false);
      });
      testWidgets('user pages', (tester) async {
        await sweep(tester, _user, size);
      });
      testWidgets('designer pages', (tester) async {
        // Sample bookings sit around this day (the calendar opens on it).
        MockDesignerBookingRepository.clock = DateTime.now;
        await sweep(tester, _designer, size);
      });
    });
  }

  for (final scenario in [MockScenario.empty, MockScenario.error]) {
    group('${scenario.name} data', () {
      const size = Size(402, 874);
      testWidgets('user pages', (tester) async {
        reset(scenario);
        await sweep(tester, _user, size);
      });
      testWidgets('designer pages', (tester) async {
        reset(scenario);
        await sweep(tester, _designer, size);
      });
    });
  }

  // Phone text-size settings ("Large", "Largest") on a small phone.
  for (final scale in [1.3, 1.5]) {
    group('large text $scale× at 360 px', () {
      const size = Size(360, 780);
      testWidgets('sign-in and onboarding pages', (tester) async {
        await sweep(tester, _public, size, signedIn: false, textScale: scale);
      });
      testWidgets('user pages', (tester) async {
        await sweep(tester, _user, size, textScale: scale);
      });
      testWidgets('designer pages', (tester) async {
        MockDesignerBookingRepository.clock = DateTime.now;
        await sweep(tester, _designer, size, textScale: scale);
      });
    });
  }

  for (final MapEntry(key: name, value: size) in {
    'phone landscape': const Size(874, 402),
    'tablet landscape': const Size(1280, 800),
  }.entries) {
    testWidgets('main screens in $name', (tester) async {
      MockDesignerBookingRepository.clock = DateTime.now;
      await sweep(tester, _mainSignedOut, size, signedIn: false);
      await sweep(tester, _main, size);
    });
  }

  testWidgets('main screens: 48 px tap targets, labelled controls', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    addTearDown(tester.view.reset);
    final failures = <String>[];
    for (final route in [..._mainSignedOut, ..._main]) {
      reset();
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      _mainSignedOut.contains(route) ? Session.signOut() : signInFor(route);
      appRouter.go(route);
      await tester.pumpWidget(
        MaterialApp.router(
          key: UniqueKey(),
          theme: buildAppTheme(),
          routerConfig: appRouter,
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      for (final guideline in [
        androidTapTargetGuideline,
        labeledTapTargetGuideline,
      ]) {
        final result = await guideline.evaluate(tester);
        if (!result.passed) failures.add('$route: ${result.reason}');
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
      _drain(tester);
    }
    semantics.dispose();
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}

/// Sign-in screens checked in landscape and for accessibility.
const _mainSignedOut = ['/', '/login', '/signup'];

/// Main signed-in screens checked in landscape and for accessibility.
const _main = [
  '/home',
  '/home/search',
  '/home/designer/$_store',
  '/book/$_store',
  '/bookings',
  '/profile',
  '/feed',
  '/designer/home',
  '/designer/bookings',
  '/designer/services',
  '/designer/portfolio',
  '/designer/profile',
  '/designer/service/new',
];
