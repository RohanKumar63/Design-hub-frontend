import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/fit_scroll.dart';
import '../../../../../core/widgets/responsive.dart';
import '../../../../auth/presentation/widgets/auth_decorations.dart';
import '../../../../auth/presentation/widgets/auth_form_widgets.dart';
import '../../../../../app/di/services.dart';
import '../../../../../core/config/auth_config.dart';
import '../../../../auth/domain/auth_repository.dart';
import '../../../../../core/constants/app_icons.dart';

/// Step 3: create account (Figma 62:182).
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final AuthRepository? repository;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _agreed = false;

  // The customer Terms & Conditions / Privacy Policy links.
  late final _termsTap = TapGestureRecognizer()
    ..onTap = () => context.push(AppRoutes.legal('terms'));
  late final _privacyTap = TapGestureRecognizer()
    ..onTap = () => context.push(AppRoutes.legal('privacy'));
  bool _busy = false;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _letter = RegExp(r'[A-Za-z]');
  static final _digit = RegExp(r'\d');

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    if (name.isEmpty) {
      _toast('Enter your full name');
      return;
    }
    if (!_emailPattern.hasMatch(email)) {
      _toast('Enter a valid email address');
      return;
    }
    if (!_agreed) {
      _toast('Please accept the Terms of Service and Privacy Policy');
      return;
    }
    if (_password.text.length < AuthConfig.minPasswordLength) {
      _toast(
        'Password must be at least ${AuthConfig.minPasswordLength} characters',
      );
      return;
    }
    if (!_letter.hasMatch(_password.text) || !_digit.hasMatch(_password.text)) {
      _toast('Password needs at least one letter and one number');
      return;
    }
    if (_password.text != _confirm.text) {
      _toast('Passwords do not match');
      return;
    }
    setState(() => _busy = true);
    try {
      final challenge = await (widget.repository ?? Services.instance.auth)
          .registerUser(fullName: name, email: email, password: _password.text);
      if (!mounted) return;
      // Not signed in yet: the emailed code proves the address first. Only
      // the email and name go to the next screen, never the password.
      context.push(AppRoutes.signupVerify, extra: challenge);
    } on AuthException catch (e) {
      if (mounted) _toast(e.message);
    } catch (_) {
      if (mounted) _toast('Could not create your account. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // Replaces the message on screen: a second try shows its own error at
  // once instead of waiting behind the previous one.
  void _toast(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final linkStyle = AppText.body(
      size: 11,
      weight: FontWeight.w600,
      color: AppColors.secondary,
    );
    final bodyStyle = AppText.body(
      size: 11,
      color: AppColors.textHint,
      height: 1.4,
    );

    return Scaffold(
      backgroundColor: AppColors.authBackground,
      body: Stack(
        children: [
          const AuthWaveFooter(height: 204),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: FitScroll(
                    padding: const EdgeInsets.fromLTRB(24, 0, 20, 24),
                    child: ResponsiveCenter(
                      maxWidth: 520,
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AuthBackButton(
                          onPressed: () => context.go(AppRoutes.login),
                        ),
                        const SizedBox(height: 6),
                        const StepLabel('Step 3 of 4'),
                        const SizedBox(height: 8),
                        Text(
                          'Create Your Account',
                          style: AppText.heading(
                            size: 34,
                            color: AppColors.primaryDark,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Join Flaunze and discover amazing designers.',
                          style: AppText.body(
                            size: 13,
                            color: AppColors.textHint,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        StackedField(
                          label: 'Full Name',
                          hint: 'e.g. Rohan Kumar',
                          iconAsset: AppIcons.user,
                          controller: _name,
                          keyboardType: TextInputType.name,
                          autofillHints: const [AutofillHints.name],
                        ),
                        const SizedBox(height: 12),
                        StackedField(
                          label: 'Email Address',
                          hint: 'e.g. rohan@example.com',
                          iconAsset: AppIcons.mail,
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                        ),
                        const SizedBox(height: 12),
                        StackedField(
                          label: 'Password',
                          hint: 'Min. 8 characters',
                          iconAsset: AppIcons.lock,
                          controller: _password,
                          obscure: _hidePassword,
                          autofillHints: const [AutofillHints.newPassword],
                          onToggleObscure: () =>
                              setState(() => _hidePassword = !_hidePassword),
                        ),
                        const SizedBox(height: 12),
                        StackedField(
                          label: 'Confirm Password',
                          hint: 'Re-enter your password',
                          iconAsset: AppIcons.lock,
                          controller: _confirm,
                          obscure: _hideConfirm,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _busy ? null : _signUp(),
                          onToggleObscure: () =>
                              setState(() => _hideConfirm = !_hideConfirm),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            AppCheckbox(
                              value: _agreed,
                              semanticLabel: 'Accept the Terms of Service and Privacy Policy',
                              onChanged: (v) => setState(() => _agreed = v),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text.rich(
                                TextSpan(
                                  text: 'I agree to the ',
                                  style: bodyStyle,
                                  children: [
                                    TextSpan(
                                      text: 'Terms of Service',
                                      style: linkStyle,
                                      recognizer: _termsTap,
                                    ),
                                    TextSpan(text: ' and ', style: bodyStyle),
                                    TextSpan(
                                      text: 'Privacy Policy',
                                      style: linkStyle,
                                      recognizer: _privacyTap,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        AppButton(
                          label: 'Sign Up',
                          iconAsset: AppIcons.arrowRight,
                          loading: _busy,
                          onPressed: _busy ? null : _signUp,
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: AuthSwitchPrompt(
                            prompt: 'Already have an account?',
                            action: 'Log In',
                            onTap: () => context.go(AppRoutes.login),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              ],
            ),
          ),
          const LeafDecoration(
            asset: 'assets/icons/leaf_signup.svg',
            cx: 376,
            cy: 110,
            width: 146.2,
            height: 109.4,
            angleDeg: 20.04,
          ),
        ],
      ),
    );
  }
}
