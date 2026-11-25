import 'package:design_hub/app/di/services.dart';
import 'package:design_hub/app/router/app_router.dart';
import 'package:design_hub/app/router/app_routes.dart';
import 'package:design_hub/app/theme/app_theme.dart';
import 'package:design_hub/core/mock/mock_accounts.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/features/auth/data/mock_auth_repository.dart';
import 'package:design_hub/features/auth/domain/auth_repository.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/designer/auth/domain/designer_auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _openLogin(WidgetTester tester) async {
  tester.view.physicalSize = const Size(402, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  appRouter.go(AppRoutes.designerLogin);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await _settle(tester);
}

Future<void> _logIn(WidgetTester tester, MockAccount account) async {
  final fields = find.byType(TextField);
  await tester.enterText(fields.at(0), account.email);
  await tester.enterText(fields.at(1), account.password);
  await tester.tap(find.text('Log In'));
  await _settle(tester);
}

void main() {
  setUp(() {
    Session.signOut();
    MockAuthRepository.reset();
    PendingDesignerLogin.clear();
    Services.instance = Services.mock();
  });

  test('the mock refuses an under-review designer once', () async {
    const auth = MockAuthRepository();
    final a = MockAccounts.pendingDesigner;
    await expectLater(
      auth.login(email: a.email, password: a.password, role: UserRole.designer),
      throwsA(isA<AccountUnderReviewException>()),
    );
    final user = await auth.login(
      email: a.email,
      password: a.password,
      role: UserRole.designer,
    );
    expect(user.role, UserRole.designer);
  });

  testWidgets('under review: login opens the status page, not an error', (
    tester,
  ) async {
    await _openLogin(tester);
    await _logIn(tester, MockAccounts.pendingDesigner);

    // On the status page, still signed out, no error on a login form.
    expect(find.text('Check Status'), findsOneWidget);
    expect(find.text('Log In'), findsNothing);
    expect(Session.isSignedIn, isFalse);
    expect(PendingDesignerLogin.value, isNotNull);

    // The team approves (the mock's next login passes): Check Status
    // signs the designer in and the page turns to approved.
    await tester.tap(find.text('Check Status'));
    await _settle(tester);
    expect(find.text('Set Up Your Store'), findsOneWidget);
    expect(Session.isSignedIn, isTrue);
    expect(PendingDesignerLogin.value, isNull);

    // Continue goes in (the mock store is already set up → dashboard).
    await tester.ensureVisible(find.text('Set Up Your Store'));
    await tester.tap(find.text('Set Up Your Store'));
    await _settle(tester);
    expect(
      appRouter.routerDelegate.currentConfiguration.uri.path,
      AppRoutes.designerHome,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Back from the status page forgets the login', (tester) async {
    await _openLogin(tester);
    await _logIn(tester, MockAccounts.pendingDesigner);
    expect(find.text('Check Status'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await _settle(tester);
    expect(find.text('Log In'), findsOneWidget);
    expect(PendingDesignerLogin.value, isNull);
  });

  testWidgets('an approved designer logs straight in', (tester) async {
    await _openLogin(tester);
    await _logIn(tester, MockAccounts.designer);
    expect(find.text('Check Status'), findsNothing);
    expect(Session.isSignedIn, isTrue);
    expect(PendingDesignerLogin.value, isNull);
  });
}
