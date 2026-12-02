import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flaunze/app/di/services.dart';
import 'package:flaunze/app/theme/app_theme.dart';
import 'package:flaunze/core/widgets/app_frame.dart';
import 'package:flaunze/core/widgets/responsive.dart';
import 'package:flaunze/features/auth/presentation/screens/role_selection_screen.dart';
import 'package:flaunze/features/auth/presentation/screens/welcome_screen.dart';
import 'package:flaunze/features/designer/auth/presentation/screens/designer_login_screen.dart';
import 'package:flaunze/features/user/auth/presentation/screens/login_screen.dart';
import 'package:flaunze/features/user/discovery/presentation/screens/user_home_screen.dart';
import 'package:flaunze/features/user/shell/presentation/widgets/user_bottom_nav.dart';

import 'support/test_session.dart';

Future<void> _pumpSized(
  WidgetTester tester,
  Size size,
  Widget child,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: AppFrame(child: child),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  setUp(() {
    Services.instance = Services.mock();
    signInFor('/home');
  });

  test('Responsive gridColumns scales on tablet and keeps mobile unchanged', () {
    expect(Responsive.gridColumns(390), 2);
    expect(Responsive.gridColumns(600), 2);
    expect(Responsive.gridColumns(768), 3);
    expect(Responsive.gridColumns(1024), 4);
  });

  testWidgets('AppFrame fills full tablet width without letterboxing', (
    tester,
  ) async {
    await _pumpSized(
      tester,
      const Size(1024, 1366),
      const Scaffold(body: SizedBox.expand()),
    );
    final scaffoldBox = tester.renderObject<RenderBox>(find.byType(Scaffold));
    expect(scaffoldBox.size.width, 1024);
  });

  testWidgets('Mobile screens stay full-width without tablet centering', (
    tester,
  ) async {
    await _pumpSized(tester, const Size(393, 852), const LoginScreen());
    final scaffoldBox = tester.renderObject<RenderBox>(find.byType(Scaffold));
    expect(scaffoldBox.size.width, 393);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tablet Welcome, Role, Login, Designer Login, and Home render '
      'cleanly without overflow', (tester) async {
    for (final screen in const <Widget>[
      WelcomeScreen(),
      RoleSelectionScreen(),
      LoginScreen(),
      DesignerLoginScreen(),
      Scaffold(body: UserHomeScreen()),
    ]) {
      await _pumpSized(tester, const Size(1024, 1366), screen);
      expect(
        tester.takeException(),
        isNull,
        reason: 'Unexpected layout error on ${screen.runtimeType}',
      );
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Tablet UserBottomNav stays pinned at the bottom of Scaffold', (
    tester,
  ) async {
    await _pumpSized(
      tester,
      const Size(1024, 1366),
      Scaffold(
        body: const SizedBox.expand(),
        bottomNavigationBar: UserBottomNav(
          currentTab: UserTab.home,
          onSelected: (_) {},
        ),
      ),
    );
    final navRect = tester.getRect(find.byType(UserBottomNav));
    expect(navRect.top, greaterThan(1200));
    final capsuleRect = tester.getRect(
      find
          .descendant(
            of: find.byType(UserBottomNav),
            matching: find.byType(ConstrainedBox),
          )
          .first,
    );
    expect(capsuleRect.width, lessThanOrEqualTo(520));
  });

  testWidgets('Tablet LoginScreen keeps top bar near top of screen', (
    tester,
  ) async {
    await _pumpSized(tester, const Size(1024, 1366), const LoginScreen());
    final skipRect = tester.getRect(find.text('Skip'));
    expect(skipRect.top, lessThan(100));
  });
}
