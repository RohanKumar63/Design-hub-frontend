import 'package:design_hub/features/auth/data/mock_auth_repository.dart';
import 'package:design_hub/features/designer/auth/presentation/screens/designer_login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, {bool fail = false}) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: DesignerLoginScreen(
        repository: MockAuthRepository(simulateError: fail),
      ),
    ),
  );
}

void main() {
  testWidgets('empty form shows both field errors', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Log In'));
    await tester.pump();
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsNWidgets(2)); // hint + error
  });

  testWidgets('backend rejection is shown on the form', (tester) async {
    await _pump(tester, fail: true);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'a@designhub.com');
    await tester.enterText(fields.at(1), 'secret123');
    await tester.tap(find.text('Log In'));
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.text('Something went wrong. Please try again.'),
      findsOneWidget,
    );
  });
}
