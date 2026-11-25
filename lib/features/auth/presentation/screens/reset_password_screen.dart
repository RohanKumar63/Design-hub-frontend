import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/services.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/config/auth_config.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/session/session.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../domain/auth_repository.dart';
import '../widgets/recovery_widgets.dart';
import 'verify_otp_screen.dart';

/// Set a new password (Figma 261:594).
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.args, this.repository});

  final ResetPasswordArgs args;

  /// `null` = the app-wide one from [Services] (mock or API).
  final AuthRepository? repository;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  AuthRepository get _repository => widget.repository ?? Services.instance.auth;

  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _busy = false;
  String? _passwordError;
  String? _confirmError;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool _validate() {
    final passwordError = _password.text.length < AuthConfig.minPasswordLength
        ? 'Use at least ${AuthConfig.minPasswordLength} characters'
        : null;
    final confirmError = _confirm.text != _password.text
        ? 'Passwords do not match'
        : null;
    setState(() {
      _passwordError = passwordError;
      _confirmError = passwordError == null ? confirmError : null;
    });
    return passwordError == null && confirmError == null;
  }

  Future<void> _submit() async {
    if (!_validate()) return;
    setState(() => _busy = true);
    try {
      await _repository.resetPassword(
        email: widget.args.email,
        otp: widget.args.otp,
        newPassword: _password.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated. Please log in.')),
      );
      context.go(AppRoutes.loginFor(Session.role));
    } on AuthException catch (e) {
      if (mounted) setState(() => _confirmError = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _confirmError = 'Something went wrong. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RecoveryScaffold(
      tagline: 'Beautiful Designs\nBrighter You',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: AppLogo.medium()),
            const SizedBox(height: 22),
            const Eyebrow('Create new password'),
            const SizedBox(height: 6),
            const RecoveryHeading(
              'Set a New Password',
              size: 27,
              height: 33 / 27,
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 290),
              child: Text(
                'Your new password must be different from your previous one.',
                style: AppText.body(
                  size: 13,
                  color: AppColors.textSecondary,
                  height: 19 / 13,
                ),
              ),
            ),
            const SizedBox(height: 24),
            RecoveryField(
              controller: _password,
              hint: 'Enter new password',
              iconAsset: AppIcons.lock,
              obscure: _hidePassword,
              onToggleObscure: () =>
                  setState(() => _hidePassword = !_hidePassword),
              textInputAction: TextInputAction.next,
              errorText: _passwordError,
              onChanged: (_) {
                if (_passwordError != null) {
                  setState(() => _passwordError = null);
                }
              },
            ),
            const SizedBox(height: 13),
            RecoveryField(
              controller: _confirm,
              hint: 'Confirm new password',
              iconAsset: AppIcons.lock,
              obscure: _hideConfirm,
              onToggleObscure: () =>
                  setState(() => _hideConfirm = !_hideConfirm),
              textInputAction: TextInputAction.done,
              errorText: _confirmError,
              onChanged: (_) {
                if (_confirmError != null) setState(() => _confirmError = null);
              },
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 40),
            RecoveryButton(
              label: 'Reset Password',
              loading: _busy,
              onPressed: _submit,
            ),
            const SizedBox(height: 14),
            const Center(child: BackToLoginLink()),
          ],
        ),
      ),
    );
  }
}
