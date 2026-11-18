import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/router/auth_guard.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/session_store.dart';
import 'package:design_hub/features/reels/presentation/widgets/reel_view.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 900));
  await tester.pumpAndSettle();
}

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

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });
  setUp(() {
    MockBackend.resetContent();
    Services.instance = Services.mock();
    Session.signOut();
  });
  tearDown(Session.signOut);

  testWidgets('Welcome → Skip opens Home as a guest', (tester) async {
    await _open(tester, AppRoutes.welcome);
    await tester.tap(find.text('Skip'));
    await _settle(tester);
    expect(Session.isGuest, isTrue);
    expect(find.text('Designer Marketplace'), findsOneWidget); // Home
     // Home's sample data finishes loading.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('Login → Skip opens Home as a guest', (tester) async {
    await _open(tester, AppRoutes.login);
    await tester.tap(find.text('Skip'));
    await _settle(tester);
    expect(Session.isGuest, isTrue);
     await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  test('a guest is never saved on the phone', () async {
    final store = MemorySessionStore();
    Session.store = store;
    Session.startGuest();
    expect(await store.read(), isNull);
    expect(Session.accessToken, isNull);
  });

  test('account pages send a guest to Profile; browsing stays open', () {
    Session.startGuest();
    expect(appRedirect(AppRoutes.userCoins), AppRoutes.profile);
    expect(appRedirect(AppRoutes.userWishlist), AppRoutes.profile);
    expect(appRedirect(AppRoutes.userEditProfile), AppRoutes.profile);
    expect(appRedirect(AppRoutes.userNotifications), AppRoutes.profile);
    expect(appRedirect(AppRoutes.following), AppRoutes.profile);
    for (final open in [
      AppRoutes.home,
      AppRoutes.search,
      AppRoutes.feed,
      AppRoutes.reels,
      AppRoutes.profile,
      AppRoutes.designerProfile('aarna-couture'),
      AppRoutes.designerPosts('aarna-couture'),
    ]) {
      expect(appRedirect(open), isNull, reason: open);
    }
  });

  testWidgets('guest Profile: Log in ends the guest visit', (tester) async {
    Session.startGuest();
    await _open(tester, AppRoutes.userCoins); // → Profile
    expect(find.text('Log in to continue'), findsOneWidget);
    await tester.tap(find.text('Log in'));
    await _settle(tester);
    expect(Session.isSignedIn, isFalse);
    expect(find.text('Welcome Back!'), findsOneWidget); // Login
  });

  testWidgets('guest likes a reel: the login sheet, no like', (tester) async {
    Session.startGuest();
    await _open(tester, AppRoutes.reels);
    final before = tester.widget<ReelView>(find.byType(ReelView).first).reel;
    await tester.tap(find.bySemanticsLabel(RegExp('likes')).first);
    await _settle(tester);
    expect(find.text('Log in to continue'), findsOneWidget);
    expect(find.text('Log in to like reels and earn coins.'), findsOneWidget);
    final after = tester.widget<ReelView>(find.byType(ReelView).first).reel;
    expect(after.isLiked, before.isLiked);
    expect(find.text('+1 Coin Earned!'), findsNothing);
  });

  testWidgets('guest follows a store: the login sheet', (tester) async {
    Session.startGuest();
    await _open(tester, AppRoutes.designerProfile('aarna-couture'));
    await tester.tap(find.text('Follow').first);
    await _settle(tester);
    expect(find.text('Log in to follow designers.'), findsOneWidget);
    expect(
      Services.instance.followStore.isFollowing('aarna-couture'),
      isFalse,
    );
  });

  test('a protected route (401) never signs a guest out', () async {
    Session.startGuest();
    final api = ApiClient(
      baseUrl: 'https://api.test',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'message': 'A Bearer access token is required'}),
          401,
        ),
      ),
    );
    await expectLater(api.get('/api/profile'), throwsA(isA<ApiException>()));
    expect(Session.isGuest, isTrue);
  });
}
