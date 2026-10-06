import 'package:design_hub/core/config/auth_config.dart';
import 'package:design_hub/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:design_hub/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:design_hub/features/auth/presentation/screens/verify_otp_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _host(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: child));
}

void main() {
  testWidgets('forgot password rejects an invalid email', (tester) async {
    await _host(tester, const ForgotPasswordScreen());
    await tester.tap(find.text('Send OTP'));
    await tester.pump();
    expect(find.text('Enter a valid email address'), findsOneWidget);
  });

  testWidgets('OTP: countdown, wrong code error, resend unlock', (
    tester,
  ) async {
    await _host(tester, const VerifyOtpScreen(email: 'rohan@gmail.com'));
    expect(find.text('rohan@gmail.com'), findsOneWidget);
    expect(find.text('00:${AuthConfig.otpResendSeconds}'), findsOneWidget);

    // Incomplete code: button is disabled.
    await tester.enterText(find.byType(TextField), '123');
    await tester.pump();
    final button = tester.widget<InkWell>(
      find
          .descendant(of: find.byType(Ink), matching: find.byType(InkWell))
          .first,
    );
    expect(button.onTap, isNull);

    // Wrong full code auto-submits and shows the error.
    await tester.enterText(find.byType(TextField), '000000');
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.text('That OTP is incorrect. Please try again.'),
      findsOneWidget,
    );

    // After the countdown the "Resend in" block disappears.
    await tester.pump(Duration(seconds: AuthConfig.otpResendSeconds));
    expect(find.text('Resend in'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reset password validates length and match', (tester) async {
    await _host(
      tester,
      const ResetPasswordScreen(
        args: ResetPasswordArgs(email: 'a@b.co', otp: '123456'),
      ),
    );
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'short');
    await tester.tap(find.text('Reset Password'));
    await tester.pump();
    expect(
      find.text('Use at least ${AuthConfig.minPasswordLength} characters'),
      findsOneWidget,
    );

    await tester.enterText(fields.at(0), 'longenough1');
    await tester.enterText(fields.at(1), 'different1');
    await tester.tap(find.text('Reset Password'));
    await tester.pump();
    expect(find.text('Passwords do not match'), findsOneWidget);
  });
}
