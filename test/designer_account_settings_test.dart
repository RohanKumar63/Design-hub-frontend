import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:go_router/go_router.dart';

import 'package:flaunze/app/router/app_router.dart';
import 'package:flaunze/app/router/app_routes.dart';
import 'package:flaunze/app/theme/app_theme.dart';
import 'package:flaunze/core/utils/formatters.dart';
import 'package:flaunze/features/designer/account/data/mock_account_settings_repository.dart';
import 'package:flaunze/features/designer/account/domain/account_settings.dart';
import 'package:flaunze/features/designer/account/presentation/screens/change_password_screen.dart';
import 'package:flaunze/features/designer/account/presentation/screens/delete_account_screen.dart';
import 'package:flaunze/features/designer/account/presentation/screens/notification_settings_screen.dart';
import 'package:flaunze/features/designer/profile/presentation/screens/edit_profile_screen.dart';

import 'support/test_session.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _pumpScreen(WidgetTester tester, Widget screen) async {
  _phone(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: screen),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> _openRoute(WidgetTester tester, String location) async {
  _phone(tester);
  signInFor(location);
  appRouter.go(location);
  await tester.pumpWidget(
    MaterialApp.router(theme: buildAppTheme(), routerConfig: appRouter),
  );
  await tester.runAsync(() async {
    final element = tester.element(find.byType(Scaffold).first);
    for (final f in [
      ...Directory('assets/images').listSync(),
    ].whereType<File>().where((f) => !f.path.endsWith('.gif'))) {
      // The animated splash GIF never finishes precaching in tests.
      await precacheImage(
        AssetImage(f.path.replaceAll(Platform.pathSeparator, '/')),
        element,
      );
    }
  });
  await tester.pump(const Duration(milliseconds: 900));
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder target) =>
    tester.scrollUntilVisible(
      target,
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );

/// Records what was saved.
class _SpyRepo extends MockAccountSettingsRepository {
  _SpyRepo();

  NotificationSettings? saved;
  bool deleted = false;

  @override
  Future<NotificationSettings> saveNotificationSettings(
    NotificationSettings settings,
  ) async => saved = settings;

  @override
  Future<String> deleteAccount({required String password}) async {
    deleted = true;
    return 'Your account has been scheduled for permanent deletion in 3 days.';
  }
}

void main() {
  setUpAll(() async {
    await _loadFont('Montserrat', 'assets/google_fonts/Montserrat.ttf');
    await _loadFont(
      'PlayfairDisplay',
      'assets/google_fonts/PlayfairDisplay.ttf',
    );
  });
  setUp(MockAccountSettingsRepository.reset);

  test('minutesOfDay formats quiet hours', () {
    expect(Formatters.minutesOfDay(22 * 60), '10:00 PM');
    expect(Formatters.minutesOfDay(7 * 60), '07:00 AM');
  });

  group('every page renders inside the designer shell', () {
    for (final (route, text) in [
      ('/designer/profile/notifications', 'Notification Settings'),
      ('/designer/profile/password', 'Change Password'),
      ('/designer/profile/delete', 'What will be deleted?'),
    ]) {
      testWidgets(route, (tester) async {
        await _openRoute(tester, route);
        expect(tester.takeException(), isNull);
        expect(find.text(text), findsWidgets);
        expect(find.text('Collection'), findsOneWidget);
      });
    }

    testWidgets('account deleted page has no nav and a way out', (
      tester,
    ) async {
      await _openRoute(tester, '/designer/account-deleted');
      expect(tester.takeException(), isNull);
      expect(find.text('Account Deleted'), findsOneWidget);
      expect(find.text('Collection'), findsNothing);
      await _scrollTo(tester, find.text('Back to Welcome'));
      expect(find.text('Back to Welcome'), findsOneWidget);
    });
  });

  testWidgets('profile rows open the settings pages', (tester) async {
    await _openRoute(tester, '/designer/profile');
    final row = find.text('Notification Settings');
    await _scrollTo(tester, row);
    // Lift it clear of the floating nav bar before tapping.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('Manage Notifications'), findsOneWidget);
  });

  testWidgets('designer store Edit Profile opens without navigator key error', (
    tester,
  ) async {
    await _openRoute(tester, AppRoutes.designerAccount);
    await tester.tap(find.text('View Store'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pumpAndSettle();
    final edit = find.text('Edit Profile');
    await tester.tap(edit);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(EditProfileScreen), findsOneWidget);
  });

  testWidgets('notification toggles are saved', (tester) async {
    final repo = _SpyRepo();
    await _pumpScreen(tester, NotificationSettingsScreen(repository: repo));
    expect(find.text('10:00 PM'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('SMS Notifications').last);
    await tester.pump();
    final save = find.text('Save Settings');
    await _scrollTo(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repo.saved?.sms, isTrue);
    expect(repo.saved?.push, isTrue);
    expect(find.text('Settings saved'), findsOneWidget);
  });

  group('change password', () {
    Future<void> fill(
      WidgetTester tester, {
      required String current,
      required String next,
      required String confirm,
    }) async {
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), current);
      await tester.enterText(fields.at(1), next);
      await tester.enterText(fields.at(2), confirm);
      final submit = find.text('Update Password');
      await _scrollTo(tester, submit);
      await tester.tap(submit);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    testWidgets('checks length and match', (tester) async {
      await _pumpScreen(tester, const ChangePasswordScreen());
      await fill(tester, current: 'oldpass12', next: 'short', confirm: 'x');
      expect(find.text('Use at least 8 characters'), findsOneWidget);
      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('wrong current password shows on that field', (tester) async {
      await _pumpScreen(tester, const ChangePasswordScreen());
      await fill(
        tester,
        current: MockAccountSettingsRepository.wrongPassword,
        next: 'newpass123',
        confirm: 'newpass123',
      );
      expect(find.text('Your current password is incorrect.'), findsOneWidget);
    });

    testWidgets('success shows a message', (tester) async {
      await _pumpScreen(tester, const ChangePasswordScreen());
      await fill(
        tester,
        current: 'oldpass12',
        next: 'newpass123',
        confirm: 'newpass123',
      );
      expect(find.text('Password updated'), findsOneWidget);
    });
  });

  testWidgets('delete needs the tick and DELETE typed', (tester) async {
    final repo = _SpyRepo();
    _phone(tester);
    final router = GoRouter(
      initialLocation: '/delete',
      routes: [
        GoRoute(
          path: '/delete',
          builder: (_, _) =>
              Scaffold(body: DeleteAccountScreen(repository: repo)),
        ),
        GoRoute(
          path: AppRoutes.welcome,
          builder: (_, _) => const Text('welcome page'),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
    );
    await tester.pumpAndSettle();
    final button = find.text('Delete My Account');
    await _scrollTo(tester, button);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
    await tester.pumpAndSettle();

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(repo.deleted, isFalse);

    await tester.enterText(find.byType(TextField), 'MyPassword@123');
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(repo.deleted, isFalse, reason: 'checkbox not ticked yet');

    await tester.tap(find.textContaining('I understand'));
    await tester.pump();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(repo.deleted, isTrue);
    expect(find.text('welcome page'), findsOneWidget);
  });
}
