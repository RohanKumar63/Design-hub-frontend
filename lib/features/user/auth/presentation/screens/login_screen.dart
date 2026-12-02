import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/constants/app_images.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/session/user_role.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_messenger.dart';
import '../../../../../core/widgets/fit_scroll.dart';
import '../../../../../core/widgets/responsive.dart';
import '../../../../auth/domain/auth_repository.dart';
import '../../../../auth/presentation/widgets/auth_decorations.dart';
import '../../../../auth/presentation/widgets/auth_form_widgets.dart';
import '../../../../auth/presentation/widgets/demo_login_hint.dart';
import '../require_account.dart';

/// Step 2: log in (Figma 62:170).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final AuthRepository? repository;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _obscure = true;
  bool _busy = false;
  String? _error;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _logIn() async {
    final email = _email.text.trim();
    final error = !_emailPattern.hasMatch(email)
        ? 'Enter a valid email address'
        : _password.text.isEmpty
        ? 'Enter your password'
        : null;
    setState(() => _error = error);
    if (error != null) return;

    setState(() => _busy = true);
    try {
      final user = await (widget.repository ?? Services.instance.auth).login(
        email: email,
        password: _password.text,
        role: UserRole.user,
      );
      if (!mounted) return;
      Session.signIn(user);
      context.go(AppRoutes.home);
      if (user.deletionCancelled) {
        showAppSnackBar(
          'Welcome back! Your account deletion request has been cancelled.',
          duration: const Duration(seconds: 5),
        );
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not log in. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.authBackground,
      body: Stack(
        children: [
          const AuthWaveFooter(height: 158),
          // Behind the text, so the subtitle stays readable.
          const LeafDecoration(
            asset: 'assets/icons/leaf_login.svg',
            cx: 380,
            cy: 139,
            width: 146.2,
            height: 141.7,
            angleDeg: 18.97,
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: FitScroll(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: ResponsiveCenter(
                      maxWidth: 520,
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AuthBackButton(
                              onPressed: () => context.go(AppRoutes.role),
                            ),
                            const Spacer(),
                            // Look around first; log in when liking etc.
                            TextButton(
                              onPressed: () => browseAsGuest(context),
                              child: Text(
                                'Skip',
                                style: AppText.body(
                                  size: 14,
                                  weight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Text(
                          'Welcome Back!',
                          style: AppText.heading(
                            size: 32,
                            color: AppColors.primaryDark,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Login to continue your journey with Flaunze',
                          style: AppText.body(
                            size: 13,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Center(
                          child: SizedBox(
                            height: 170,
                            child: Image.asset(
                              AppImages.loginHero,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        LabeledField(
                          label: 'Email address',
                          hint: 'yourname@example.com',
                          iconAsset: AppIcons.mail,
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                        ),
                        const SizedBox(height: 10),
                        LabeledField(
                          label: 'Password',
                          hint: 'Enter your password',
                          iconAsset: AppIcons.lock,
                          controller: _password,
                          obscure: _obscure,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _busy ? null : _logIn(),
                          autofillHints: const [AutofillHints.password],
                          onToggleObscure: () =>
                              setState(() => _obscure = !_obscure),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () =>
                                context.push(AppRoutes.forgotPassword),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              minimumSize: const Size(48, 40),
                            ),
                            child: Text(
                              'Forgot password?',
                              style: AppText.body(
                                size: 12,
                                weight: FontWeight.w600,
                                color: AppColors.secondary,
                              ),
                            ),
                          ),
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              _error!,
                              style: AppText.body(
                                size: 12,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        AppButton(
                          label: 'Log In',
                          height: 52,
                          radius: 14,
                          background: AppColors.primaryDark,
                          loading: _busy,
                          onPressed: _busy ? null : _logIn,
                        ),
                        const SizedBox(height: 10),
                        DemoLoginHint(
                          role: UserRole.user,
                          onFill: (email, password) => setState(() {
                            _email.text = email;
                            _password.text = password;
                            _error = null;
                          }),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: AuthSwitchPrompt(
                            prompt: "Don't have an account?",
                            action: 'Sign Up',
                            size: 11,
                            onTap: () => context.go(AppRoutes.signup),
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
        ],
      ),
    );
  }
}
