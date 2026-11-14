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
import 'package:design_hub/features/user/account/data/mock_user_account_repository.dart';

import '../support/test_session.dart';

/// Golden images of the key screens, so colour and theme changes show up as
/// a visible before/after diff. Pages whose content depends on today's date
/// (bookings, calendars, dashboard) are left out so the images stay stable.
///
/// Regenerate after an intended visual change:
///   flutter test --update-goldens test/goldens
const _store = 'aarna-couture';

const _screens = <String, String>{
  'store_full': '/home/designer/aarna-couture',
};
const _unused = <String, String>{
  'login': '/login',
  'signup': '/signup',
  'role': '/role',
  'user_home': '/home',
  'user_search': '/home/search',
  'store': '/home/designer/$_store',
  'store_services': '/home/designer/$_store/services',
  'user_profile': '/profile',
  'user_account': '/profile/account',
  'user_help': '/profile/help',
  'user_feed': '/feed',
  'designer_services': '/designer/services',
  'designer_service_form': '/designer/service/new',
  'designer_portfolio': '/designer/portfolio',
  'designer_profile': '/designer/profile',
  'designer_edit_profile': '/designer/profile/edit',
  'designer_notifications_settings': '/designer/profile/notifications',
  'designer_password': '/designer/profile/password',
  'designer_support': '/designer/profile/support',
};

const _signedOut = {'/login', '/signup', '/role'};

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

// ignore_for_file: unused_element
void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });

  setUp(() {
    MockScenario.current = MockScenario.normal;
    MockBackend.resetContent();
    MockUserAccountRepository.reset();
    Services.instance = Services.mock();
  });

  for (final MapEntry(key: name, value: route) in _screens.entries) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = const Size(402, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      _signedOut.contains(route) ? Session.signOut() : signInFor(route);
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
      // Decode every bundled picture on the page, so it is in the image
      // whether or not an earlier test already loaded it. Photos come from
      // the CDN, which tests cannot reach: they show their placeholder.
      await tester.runAsync(() async {
        for (final e in find.byType(Image).evaluate()) {
          final image = (e.widget as Image).image;
          if (image is AssetBundleImageProvider) {
            await precacheImage(image, e);
          }
        }
      });
      await tester.pump();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('_preview_$name.png'),
      );
      await tester.pumpWidget(const SizedBox());
      // Long enough for the image cache's retry timers after a failed
      // (offline) photo download.
      await tester.pump(const Duration(minutes: 1));
    });
  }
}
