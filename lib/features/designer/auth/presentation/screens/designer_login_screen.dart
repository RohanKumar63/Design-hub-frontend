import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/session/user_role.dart';
import '../../../../../core/widgets/app_logo.dart';
import '../../../../../core/widgets/app_messenger.dart';
import '../../../../../app/di/services.dart';
import '../../../../auth/presentation/widgets/demo_login_hint.dart';
import '../../../../auth/domain/auth_repository.dart';
import '../../../../auth/presentation/widgets/auth_decorations.dart';
import '../../../../auth/presentation/widgets/recovery_widgets.dart';
import '../../../../../core/constants/app_images.dart';
import '../../../store_setup/data/designer_start.dart';
import '../../domain/designer_auth_repository.dart';

/// DESIGNER section: designer login (Figma 256:1265).
class DesignerLoginScreen extends StatefulWidget {
  const DesignerLoginScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final AuthRepository? repository;

  @override
  State<DesignerLoginScreen> createState() => _DesignerLoginScreenState();
}

class _DesignerLoginScreenState extends State<DesignerLoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  bool _busy = false;
  String? _emailError;
  String? _passwordError;
  String? _formError;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _logIn() async {
    final email = _email.text.trim();
    final emailError = _emailPattern.hasMatch(email)
        ? null
        : 'Enter a valid email address';
    final passwordError = _password.text.isEmpty ? 'Enter your password' : null;
    setState(() {
      _emailError = emailError;
      _passwordError = passwordError;
      _formError = null;
    });
    if (emailError != null || passwordError != null) return;

    setState(() => _busy = true);
    try {
      final user = await (widget.repository ?? Services.instance.auth).login(
        email: email,
        password: _password.text,
        role: UserRole.designer,
      );
      if (!mounted) return;
      Session.signIn(user);
      // Store not set up yet (or its publish failed): setup first.
      final start = await designerStartRoute();
      if (!mounted) return;
      context.go(start);
      if (user.deletionCancelled) {
        showAppSnackBar(
          'Welcome back! Your account deletion request has been cancelled.',
          duration: const Duration(seconds: 5),
        );
      } else if (user.reactivated) {
        showAppSnackBar(
          'Welcome back! Your designer account and store have been reactivated.',
          duration: const Duration(seconds: 5),
        );
      }
    } on AccountUnderReviewException {
      // Not approved yet: show where the review is, not an error.
      if (!mounted) return;
      PendingDesignerLogin.set(email: email, password: _password.text);
      context.go(AppRoutes.designerVerification);
    } on AuthException catch (e) {
      if (mounted) setState(() => _formError = e.message);
    } catch (_) {
      // A broken answer or a bug: never a silent spinner.
      if (mounted) {
        setState(() => _formError = 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RecoveryScaffold(
      showLeaf: false,
      showIllustration: false,
      showBlobs: false,
      background: const _DesignerBackdrop(),
      onBack: () => context.go(AppRoutes.role),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 220, child: AppLogo.medium()),
            const SizedBox(height: 8),
            Text(
              'Designer Login',
              style: AppText.heading(
                size: 33,
                weight: FontWeight.w700,
                color: AppColors.primary,
                height: 40 / 33,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 255),
              child: Text(
                'Welcome back! Please login to access your designer dashboard.',
                style: AppText.body(
                  size: 13.5,
                  color: AppColors.textSecondary,
                  height: 20 / 13.5,
                ),
              ),
            ),
            const SizedBox(height: 26),
            const _FieldLabel('Email Address'),
            const SizedBox(height: 8),
            RecoveryField(
              controller: _email,
              hint: 'you@flaunze.com',
              iconAsset: AppIcons.mail,
              iconInCircle: true,
              height: 40,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              errorText: _emailError,
              onChanged: (_) {
                if (_emailError != null) setState(() => _emailError = null);
              },
            ),
            const SizedBox(height: 16),
            const _FieldLabel('Password'),
            const SizedBox(height: 8),
            RecoveryField(
              controller: _password,
              hint: 'Enter your password',
              iconAsset: AppIcons.lock,
              iconInCircle: true,
              height: 40,
              obscure: _hidePassword,
              onToggleObscure: () =>
                  setState(() => _hidePassword = !_hidePassword),
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              errorText: _passwordError,
              onChanged: (_) {
                if (_passwordError != null) {
                  setState(() => _passwordError = null);
                }
              },
              onSubmitted: (_) => _logIn(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: () => context.push(AppRoutes.forgotPassword),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 0, 14),
                  child: Text('Forgot Password?', style: _linkStyle(12.5)),
                ),
              ),
            ),
            if (_formError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  _formError!,
                  style: AppText.body(size: 12, color: AppColors.error),
                ),
              ),
            RecoveryButton(label: 'Log In', loading: _busy, onPressed: _logIn),
            const SizedBox(height: 12),
            DemoLoginHint(
              role: UserRole.designer,
              onFill: (email, password) => setState(() {
                _email.text = email;
                _password.text = password;
                _emailError = _passwordError = _formError = null;
              }),
            ),
            const SizedBox(height: 12),
            const _OrDivider(),
            const SizedBox(height: 12),
            Center(
              child: GestureDetector(
                onTap: () => context.go(AppRoutes.designerSignup),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text.rich(
                    TextSpan(
                      text: "Don't have a designer account? ",
                      style: AppText.body(
                        size: 12.5,
                        color: AppColors.textSecondary,
                      ),
                      children: [
                        TextSpan(text: 'Sign Up', style: _linkStyle(12.5)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static TextStyle _linkStyle(double size) => AppText.body(
    size: size,
    weight: FontWeight.w700,
    color: AppColors.secondary,
  ).copyWith(decoration: TextDecoration.underline);
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppText.body(
      size: 13,
      weight: FontWeight.w700,
      color: AppColors.primary,
    ),
  );
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    const line = Expanded(
      child: Divider(height: 1, thickness: 1, color: AppColors.divider),
    );
    return Row(
      children: [
        line,
        const SizedBox(width: 12),
        Text('or', style: AppText.body(size: 12, color: AppColors.textHint)),
        const SizedBox(width: 12),
        line,
      ],
    );
  }
}

/// Designer-login artwork: stationery moodboard top right, wave footer.
class _DesignerBackdrop extends StatelessWidget {
  const _DesignerBackdrop();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const AuthWaveFooter(height: 160),
        Positioned(
          top: 1,
          right: 0,
          width: 234,
          height: 305,
          child: IgnorePointer(
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.centerRight,
                minWidth: 0,
                maxWidth: 407,
                child: Image.asset(
                  AppImages.designerLoginHero,
                  width: 407,
                  height: 305,
                  fit: BoxFit.fill,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
