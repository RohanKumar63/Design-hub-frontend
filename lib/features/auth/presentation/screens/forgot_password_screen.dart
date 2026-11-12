import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/services.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../domain/auth_repository.dart';
import '../widgets/recovery_widgets.dart';

/// Forgot password: ask for the registered email (Figma 261:472).
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final AuthRepository? repository;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  AuthRepository get _repository => widget.repository ?? Services.instance.auth;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _email = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final email = _email.text.trim();
    if (!_emailPattern.hasMatch(email)) {
      setState(() => _error = 'Enter a valid email address');
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      await _repository.requestPasswordReset(email);
      if (!mounted) return;
      context.push(AppRoutes.verifyOtp, extra: email);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RecoveryScaffold(
      tagline: 'Fashion Begins\nwith You',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: AppLogo.medium()),
            const SizedBox(height: 22),
            const Eyebrow('Reset password'),
            const SizedBox(height: 8),
            const RecoveryHeading('Forgot\nPassword?', height: 1.18),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(
                "No worries! Enter your registered email and we'll send you a 6-digit OTP to reset your password.",
                style: AppText.body(
                  size: 13.5,
                  color: AppColors.textSecondary,
                  height: 1.48,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Email Address',
              style: AppText.body(
                size: 13,
                weight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            RecoveryField(
              controller: _email,
              hint: 'Enter your registered email',
              iconAsset: AppIcons.mail,
              iconInCircle: true,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              errorText: _error,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _sendOtp(),
            ),
            const SizedBox(height: 20),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Column(
                  children: [
                    RecoveryButton(
                      label: 'Send OTP',
                      loading: _busy,
                      onPressed: _sendOtp,
                    ),
                    const SizedBox(height: 16),
                    const _OrDivider(),
                    const SizedBox(height: 6),
                    const BackToLoginLink(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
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
        Text(
          'OR',
          style: AppText.body(
            size: 11,
            color: AppColors.textHint,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(width: 12),
        line,
      ],
    );
  }
}
