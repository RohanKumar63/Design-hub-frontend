import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/fit_scroll.dart';
import '../../domain/user_role.dart';
import '../widgets/auth_decorations.dart';
import '../widgets/auth_form_widgets.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/widgets/app_icon.dart';

/// Step 2: log in (Figma 62:170).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.initialRole = UserRole.user});

  final UserRole initialRole;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  late UserRole _role = widget.initialRole;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _logIn() {
    if (_role == UserRole.designer) {
      // TODO(confirm): designer panel is not built yet.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Designer panel is coming soon')),
      );
      return;
    }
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
                        _RoleTabs(
                          role: _role,
                          onChanged: (r) => setState(() => _role = r),
                        ),
                        const SizedBox(height: 5),
                        Center(
                          child: SizedBox(
                            height: 161,
                            child: Image.asset(
                              'assets/images/login_hero_crop.png',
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

class _RoleTabs extends StatelessWidget {
  const _RoleTabs({required this.role, required this.onChanged});

  final UserRole role;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _Tab(
              label: 'User',
              iconAsset: AppIcons.user,
              selected: role == UserRole.user,
              onTap: () => onChanged(UserRole.user),
            ),
          ),
          Expanded(
            child: _Tab(
              label: 'Designer',
              iconAsset: AppIcons.store,
              selected: role == UserRole.designer,
              onTap: () => onChanged(UserRole.designer),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.iconAsset,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String iconAsset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : AppColors.forest;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.forest : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(iconAsset, width: 14, height: 14, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: AppText.body(
                  size: 12,
                  weight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
