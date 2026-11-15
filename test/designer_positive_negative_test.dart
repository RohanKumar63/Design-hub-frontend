import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/mock/mock_coupon_offers.dart';
import 'package:design_hub/core/network/api_client.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/auth/data/api_auth_repository.dart';
import 'package:design_hub/features/auth/data/mock_auth_repository.dart';
import 'package:design_hub/features/auth/domain/auth_repository.dart';
import 'package:design_hub/features/designer/auth/data/mock_designer_auth_repository.dart';
import 'package:design_hub/features/designer/auth/domain/designer_auth_repository.dart';
import 'package:design_hub/features/designer/auth/presentation/screens/designer_login_screen.dart';
import 'package:design_hub/features/designer/auth/presentation/screens/designer_signup_screen.dart';
import 'package:design_hub/features/designer/common/presentation/widgets/designer_field.dart';
import 'package:design_hub/features/designer/coupons/data/mock_designer_coupon_repository.dart';
import 'package:design_hub/features/designer/coupons/domain/designer_coupon.dart';
import 'package:design_hub/features/designer/profile/data/mock_designer_profile_repository.dart';
import 'package:design_hub/features/designer/profile/presentation/screens/edit_profile_screen.dart';
import 'package:design_hub/features/user/rewards/data/mock_wallet_repository.dart';

import 'support/test_session.dart';

// Positive (valid input works) and negative (bad input, server failures,
// broken responses) checks across the designer section.

void _phone(WidgetTester tester, [double height = 1800]) {
  tester.view.physicalSize = Size(402, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// A server that answers every call with [status] and [body].
ApiAuthRepository _authServer(int status, String body, {String? type}) =>
    ApiAuthRepository(
      ApiClient(
        baseUrl: 'https://api.test',
        client: MockClient(
          (_) async => http.Response(
            body,
            status,
            headers: {'content-type': type ?? 'application/json'},
          ),
        ),
      ),
    );

/// Any failure that is not an [AuthException] (a bug, a broken response).
class _CrashingLogin extends MockAuthRepository {
  @override
  Future<SignedInUser> login({
    required String email,
    required String password,
    required UserRole role,
  }) async => throw StateError('unexpected');
}

class _CrashingSignup extends MockDesignerAuthRepository {
  const _CrashingSignup();

  @override
  Future<SignupChallenge?> register(DesignerRegistration registration) async =>
      throw StateError('unexpected');
}

/// The server refuses the coupon with its own reason.
class _RefusingCoupons extends MockDesignerCouponRepository {
  const _RefusingCoupons();

  @override
  Future<DesignerCoupon> createCoupon(CouponDraft draft) async =>
      throw const ApiException(
        409,
        'You already have an active 20% coupon. Pause it first.',
      );
}

Future<void> _login(WidgetTester tester, AuthRepository repo) async {
  _phone(tester, 874);
  await tester.pumpWidget(
    MaterialApp(home: DesignerLoginScreen(repository: repo)),
  );
  final f = find.byType(TextField);
  await tester.enterText(f.at(0), '  rohit@studio.com ');
  await tester.enterText(f.at(1), 'secret123');
  await tester.tap(find.text('Log In'));
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _signup(
  WidgetTester tester, {
  DesignerAuthRepository? repo,
  String mobile = '9876543210',
  String gst = '29abcde1234f1z5',
}) async {
  _phone(tester);
  final router = GoRouter(
    initialLocation: AppRoutes.designerSignup,
    routes: [
      GoRoute(
        path: AppRoutes.designerSignup,
        builder: (_, _) => DesignerSignupScreen(authRepository: repo),
      ),
      for (final path in [
        AppRoutes.designerVerification,
        AppRoutes.signupVerify,
      ])
        GoRoute(path: path, builder: (_, _) => const Text('NEXT_STEP')),
    ],
  );
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  final f = find.byType(TextField);
  await tester.enterText(f.at(0), 'Asha Rao');
  await tester.enterText(f.at(1), 'asha.studio@gmail.com');
  await tester.enterText(f.at(2), mobile);
  await tester.enterText(f.at(3), 'longenough1');
  await tester.enterText(f.at(4), 'longenough1');
  await tester.enterText(f.at(5), 'Asha Studio');
  await tester.tap(find.text('Select your design category'));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Bridal Wear'));
  await tester.pumpAndSettle();
  await tester.enterText(f.at(7), gst);
  await tester.enterText(f.at(8), '12 MG Road');
  await tester.enterText(f.at(9), 'Indiranagar, Bangalore, Karnataka 560038');
  await tester.ensureVisible(find.text('Sign Up as Designer'));
  await tester.tap(find.text('Sign Up as Designer'));
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _editProfile(WidgetTester tester) async {
  _phone(tester, 874);
  MockDesignerProfileRepository.reset();
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: const Scaffold(
        body: EditProfileScreen(repository: MockDesignerProfileRepository()),
      ),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

/// Scrolls back up until [text] (an error under a field) is built.
Future<void> _seeError(WidgetTester tester, String text) =>
    tester.scrollUntilVisible(
      find.text(text),
      -300,
      scrollable: find.byType(Scrollable).first,
    );

Future<void> _saveProfile(WidgetTester tester) async {
  // A focused field keeps scrolling itself back into view.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump();
  final save = find.text('Save Changes');
  await tester.scrollUntilVisible(
    save,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(save);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

/// The text box of the designer field labelled [label].
Finder _field(String label) => find.descendant(
  of: find.widgetWithText(DesignerField, label),
  matching: find.byType(TextField),
);

void main() {
  setUp(() {
    MockBackend.resetContent();
    MockWalletRepository.reset();
    Services.instance = Services.mock();
  });

  group('login', () {
    testWidgets('negative: an unexpected failure still shows a message', (
      tester,
    ) async {
      await _login(tester, _CrashingLogin());
      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    test('negative: a web page instead of JSON is a login error', () async {
      final repo = _authServer(
        200,
        '<html>ngrok: endpoint offline</html>',
        type: 'text/html',
      );
      await expectLater(
        repo.login(
          email: 'rohit@studio.com',
          password: 'secret123',
          role: UserRole.designer,
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test(
      'negative: an offline ngrok tunnel says the server is offline',
      () async {
        final repo = _authServer(
          404,
          '<html><body>ERR_NGROK_3200 The endpoint is offline.</body></html>',
          type: 'text/html',
        );
        await expectLater(
          repo.login(
            email: 'rohit@studio.com',
            password: 'secret123',
            role: UserRole.designer,
          ),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              ApiClient.serverOffline,
            ),
          ),
        );
      },
    );

    test('an offline tunnel is "no answer", never "route not found"', () {
      final client = ApiClient(
        baseUrl: 'https://api.test',
        client: MockClient(
          (_) async => http.Response(
            'The endpoint is offline. ERR_NGROK_3200',
            404,
            headers: {'content-type': 'text/html'},
          ),
        ),
      );
      expect(
        client.get('/api/stores/nearby'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isOffline, 'isOffline', isTrue)
              .having((e) => e.status, 'status', isNot(404)),
        ),
      );
    });

    test('negative: an answer without a token is a login error', () async {
      final repo = _authServer(200, jsonEncode({'message': 'ok'}));
      await expectLater(
        repo.login(
          email: 'rohit@studio.com',
          password: 'secret123',
          role: UserRole.designer,
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('negative: wrong password keeps the server message', () async {
      final repo = _authServer(
        401,
        jsonEncode({'message': 'Invalid email or password'}),
      );
      await expectLater(
        repo.login(
          email: 'rohit@studio.com',
          password: 'nope',
          role: UserRole.designer,
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            'Invalid email or password',
          ),
        ),
      );
    });
  });

  group('sign up', () {
    testWidgets('positive: lower-case GST is accepted', (tester) async {
      await _signup(tester, repo: const MockDesignerAuthRepository());
      await tester.pumpAndSettle();
      expect(find.text('NEXT_STEP'), findsOneWidget);
    });

    testWidgets('negative: a mobile number starting with 5 is refused', (
      tester,
    ) async {
      await _signup(tester, mobile: '5876543210');
      expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);
    });

    testWidgets('negative: an unexpected failure still shows a message', (
      tester,
    ) async {
      await _signup(tester, repo: const _CrashingSignup());
      await tester.pumpAndSettle();
      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Sign Up as Designer'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('edit profile', () {
    testWidgets('negative: a phone number with too many digits is refused', (
      tester,
    ) async {
      await _editProfile(tester);
      await tester.enterText(_field('Phone Number'), '+91 98765 43210 98765');
      await _saveProfile(tester);
      expect(find.text('Please fix the highlighted fields.'), findsOneWidget);
      await _seeError(tester, 'Enter a valid phone number');
      expect(find.text('Enter a valid phone number'), findsOneWidget);
      expect(find.text('Profile updated'), findsNothing);
    });

    testWidgets('negative: links without a real site are refused', (
      tester,
    ) async {
      await _editProfile(tester);
      var down = true; // below at first, above the Save button after
      for (final bad in ['https://.com', 'studio.', 'ftp://files.studio.in']) {
        await tester.scrollUntilVisible(
          _field('Website'),
          down ? 300 : -300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.enterText(_field('Website'), bad);
        await _saveProfile(tester);
        await _seeError(tester, 'Enter a valid link');
        expect(find.text('Enter a valid link'), findsOneWidget, reason: bad);
        expect(find.text('Profile updated'), findsNothing, reason: bad);
        down = false;
      }
    });

    testWidgets('positive: a link without https:// is saved', (tester) async {
      await _editProfile(tester);
      await tester.scrollUntilVisible(
        _field('Website'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(_field('Website'), 'www.ashastudio.in');
      await _saveProfile(tester);
      expect(find.text('Enter a valid link'), findsNothing);
      expect(find.text('Profile updated'), findsOneWidget);
      final saved = await tester.runAsync(
        () => const MockDesignerProfileRepository().loadProfile(),
      );
      expect(saved!.website, 'https://www.ashastudio.in');
    });
  });

  group('coupons', () {
    testWidgets('negative: the server reason is shown when it refuses', (
      tester,
    ) async {
      Services.instance = Services.mock(
        designerCoupons: const _RefusingCoupons(),
      );
      _phone(tester);
      signInFor(AppRoutes.designerCouponNew);
      appRouter.go(AppRoutes.designerCouponNew);
      await tester.pumpWidget(
        MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
      );
      await _settle(tester);
      final f = find.byType(TextField);
      await tester.enterText(f.at(0), '20');
      await tester.enterText(f.at(1), '5000');
      await tester.enterText(f.at(2), '100');
      await tester.tap(find.widgetWithText(FilledButton, 'Create Coupon'));
      await _settle(tester);
      expect(
        find.text('You already have an active 20% coupon. Pause it first.'),
        findsOneWidget,
      );
    });

    testWidgets('negative: out-of-range terms are highlighted, not saved', (
      tester,
    ) async {
      _phone(tester);
      signInFor(AppRoutes.designerCouponNew);
      appRouter.go(AppRoutes.designerCouponNew);
      await tester.pumpWidget(
        MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
      );
      await _settle(tester);
      final f = find.byType(TextField);
      await tester.enterText(f.at(0), '0');
      await tester.enterText(f.at(2), '0');
      await tester.tap(find.widgetWithText(FilledButton, 'Create Coupon'));
      await _settle(tester);
      expect(find.textContaining('Enter a discount from'), findsOneWidget);
      expect(find.textContaining('coins'), findsWidgets);
      expect(find.text('Please check the highlighted fields.'), findsOneWidget);
    });

    test('redeem: positive once, then every bad case is refused', () async {
      signInFor(AppRoutes.designerCoupons);
      const repo = MockDesignerCouponRepository();
      final id = MockCouponOffers.seedPriya;
      final r = await repo.findRedemption(id);
      expect(r.status, RedemptionStatus.ready);

      Future<void> refused(Future<Object?> call) =>
          expectLater(call, throwsA(isA<RedemptionException>()));

      await refused(repo.findRedemption('FLZ-0000-0000'));
      await refused(repo.redeem(id, billAmount: 0));
      await refused(repo.redeem(id, billAmount: -100));
      await refused(repo.redeem(id, billAmount: maxRedeemBill + 1));
      await refused(repo.redeem(id, billAmount: r.minOrder - 1));

      final done = await repo.redeem(id, billAmount: r.minOrder + 1000);
      expect(done.status, RedemptionStatus.used);
      await refused(repo.redeem(id, billAmount: r.minOrder + 1000));
    });
  });
}
