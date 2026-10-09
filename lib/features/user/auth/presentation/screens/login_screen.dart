import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/fit_scroll.dart';
import '../../../../auth/presentation/widgets/auth_decorations.dart';
import '../../../../auth/presentation/widgets/auth_form_widgets.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/constants/app_images.dart';

/// Step 2: log in (Figma 62:170).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _logIn() {
    // TODO(confirm): validate credentials via the auth repository.
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: Stack(
        children: [
          const AuthWaveFooter(height: 158),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: FitScroll(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AuthBackButton(
                          onPressed: () => context.go(AppRoutes.role),
                        ),
                        const SizedBox(height: 8),
                        const StepLabel('Step 2 of 4', size: 10),
                        const SizedBox(height: 6),
                        Text(
                          'Welcome Back!',
                          style: AppText.heading(
                            size: 30,
                            color: AppColors.forest,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Login to continue your journey with DesignHub',
                          style: AppText.body(
                            size: 12,
                            color: AppColors.mutedGrey,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 15),
                        Center(
                          child: SizedBox(
                            height: 161,
                            child: Image.asset(
                              AppImages.loginHero,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        LabeledField(
                          label: 'Email address',
                          hint: 'yourname@example.com',
                          iconAsset: AppIcons.mail,
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 10),
                        LabeledField(
                          label: 'Password',
                          hint: 'Enter your password',
                          iconAsset: AppIcons.lock,
                          controller: _password,
                          obscure: _obscure,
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
                                color: AppColors.gold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        AppButton(
                          label: 'Log In',
                          iconAsset: AppIcons.arrowRight,
                          height: 46,
                          radius: 12,
                          onPressed: _logIn,
                        ),
                        const SizedBox(height: 10),
                        OrDivider(
                          textStyle: AppText.body(
                            size: 11,
                            color: AppColors.mutedGrey,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GoogleButton(
                          onPressed: () {},
                          height: 44,
                          radius: 12,
                          iconSize: 16,
                        ),
                        const SizedBox(height: 8),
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
              ],
            ),
          ),
          const LeafDecoration(
            asset: 'assets/icons/leaf_login.svg',
            cx: 380,
            cy: 139,
            width: 146.2,
            height: 141.7,
            angleDeg: 18.97,
          ),
        ],
      ),
    );
  }
}
