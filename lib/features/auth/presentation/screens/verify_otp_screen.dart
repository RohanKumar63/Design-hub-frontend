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
    }
  }

  Future<void> _verify() async {
    if (!_complete) return;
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
      if (mounted) setState(() => _error = e.message);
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
            _OtpBoxes(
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

/// Six boxes driven by one invisible text field, so keyboard input, delete,
/// paste and SMS autofill all work.
class _OtpBoxes extends StatefulWidget {
  const _OtpBoxes({
    required this.controller,
    required this.focusNode,
    required this.hasError,
    required this.onChanged,
    required this.onCompleted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final VoidCallback onCompleted;

  @override
  State<_OtpBoxes> createState() => _OtpBoxesState();
}

class _OtpBoxesState extends State<_OtpBoxes> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
    widget.focusNode.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    widget.focusNode.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    final focused = widget.focusNode.hasFocus;
    final active = text.length.clamp(0, AuthConfig.otpLength - 1);
    return Semantics(
      label: 'One-time password, ${AuthConfig.otpLength} digits',
      textField: true,
      child: GestureDetector(
        onTap: widget.focusNode.requestFocus,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < AuthConfig.otpLength; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _Box(
                    char: i < text.length ? text[i] : '',
                    highlighted: focused && i == active,
                    error: widget.hasError,
                  ),
                ],
              ],
            ),
            // Invisible field that actually receives the input.
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  maxLength: AuthConfig.otpLength,
                  showCursor: false,
                  enableInteractiveSelection: false,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    counterText: '',
                    border: InputBorder.none,
                  ),
                  onChanged: (v) {
                    widget.onChanged(v);
                    if (v.length == AuthConfig.otpLength) widget.onCompleted();
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.char,
    required this.highlighted,
    required this.error,
  });

  final String char;
  final bool highlighted;
  final bool error;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 58,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: error
              ? AppColors.error
              : highlighted
              ? AppColors.primary
              : AppColors.border,
          width: highlighted ? 1.5 : 1,
        ),
      ),
      child: Text(
        char,
        style: AppText.heading(
          size: 22,
          weight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
