import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/services.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/config/auth_config.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../domain/auth_repository.dart';
import '../widgets/otp_boxes.dart';
import '../widgets/recovery_widgets.dart';

/// Values handed to the reset-password screen after a correct OTP.
class ResetPasswordArgs {
  const ResetPasswordArgs({required this.email, required this.otp});

  final String email;
  final String otp;
}

/// Verify OTP (Figma 261:531).
class VerifyOtpScreen extends StatefulWidget {
  const VerifyOtpScreen({super.key, required this.email, this.repository});

  final String email;

  /// `null` = the app-wide one from [Services] (mock or API).
  final AuthRepository? repository;

  @override
  State<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends State<VerifyOtpScreen> {
  AuthRepository get _repository => widget.repository ?? Services.instance.auth;

  final _otp = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  int _secondsLeft = AuthConfig.otpResendSeconds;
  String? _error;
  bool _busy = false;

  bool get _complete => _otp.text.length == AuthConfig.otpLength;
  bool get _canResend => _secondsLeft == 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otp.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = AuthConfig.otpResendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) t.cancel();
      if (mounted) setState(() => _secondsLeft = _secondsLeft - 1);
    });
  }

  Future<void> _resend() async {
    if (!_canResend) return;
    try {
      await _repository.requestPasswordReset(widget.email);
      if (!mounted) return;
      _otp.clear();
      setState(() => _error = null);
      _startTimer();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('A new OTP has been sent')));
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Something went wrong. Please try again.');
      }
    }
  }

  Future<void> _verify() async {
    if (!_complete || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _repository.verifyOtp(email: widget.email, otp: _otp.text);
      if (!mounted) return;
      context.push(
        AppRoutes.resetPassword,
        extra: ResetPasswordArgs(email: widget.email, otp: _otp.text),
      );
    } on AuthException catch (e) {
      if (mounted) {
        _otp.clear();
        setState(() {
          _error = e.message;
          _busy = false;
        });
        _focus.requestFocus();
        SystemChannels.textInput.invokeMethod<void>('TextInput.show');
      }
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
    final seconds = _secondsLeft.toString().padLeft(2, '0');
    final bodyStyle = AppText.body(
      size: 13,
      color: AppColors.textSecondary,
      height: 19 / 13,
    );
    return RecoveryScaffold(
      topBlob: true,
      showLeaf: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            AppLogo.medium(),
            const SizedBox(height: 26),
            const Eyebrow('Verify OTP', align: TextAlign.center),
            const SizedBox(height: 4),
            const RecoveryHeading(
              'Enter the OTP',
              size: 30,
              height: 1.2,
              align: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              'We have sent a 6-digit OTP to',
              textAlign: TextAlign.center,
              style: bodyStyle,
            ),
            Text(
              widget.email,
              textAlign: TextAlign.center,
              style: bodyStyle.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Text(
                'Please enter the OTP below to reset your password.',
                textAlign: TextAlign.center,
                style: AppText.body(
                  size: 12.5,
                  color: AppColors.textSecondary,
                  height: 18 / 12.5,
                ),
              ),
            ),
            const SizedBox(height: 24),
            OtpBoxes(
              controller: _otp,
              focusNode: _focus,
              hasError: _error != null,
              onChanged: (_) => setState(() => _error = null),
              onCompleted: _verify,
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: AppText.body(size: 11.5, color: AppColors.error),
                ),
              ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: GestureDetector(
                    onTap: _canResend ? _resend : null,
                    behavior: HitTestBehavior.opaque,
                    child: Text.rich(
                      TextSpan(
                        text: "Didn't receive the OTP? ",
                        style: AppText.body(
                          size: 12,
                          color: AppColors.textSecondary,
                        ),
                        children: [
                          TextSpan(
                            text: 'Resend OTP',
                            style: AppText.body(
                              size: 12,
                              weight: FontWeight.w700,
                              color: _canResend
                                  ? AppColors.primary
                                  : AppColors.textHint,
                            ).copyWith(decoration: TextDecoration.underline),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!_canResend) ...[
                  const SizedBox(width: 12),
                  Container(width: 1, height: 24, color: AppColors.divider),
                  const SizedBox(width: 12),
                  Column(
                    children: [
                      Text(
                        '00:$seconds',
                        style: AppText.heading(
                          size: 15,
                          weight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        'Resend in',
                        style: AppText.body(
                          size: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            const SizedBox(height: 26),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: RecoveryButton(
                label: 'Verify OTP',
                loading: _busy,
                onPressed: _complete ? _verify : null,
              ),
            ),
            const SizedBox(height: 10),
            const BackToLoginLink(),
          ],
        ),
      ),
    );
  }
}
