import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/auth_config.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/session/user_role.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/fit_scroll.dart';
import '../../../../auth/domain/auth_repository.dart';
import '../../../../auth/presentation/widgets/auth_decorations.dart';
import '../../../../auth/presentation/widgets/auth_form_widgets.dart';
import '../../../../auth/presentation/widgets/demo_login_hint.dart';
import '../../../../auth/presentation/widgets/otp_boxes.dart';
import 'profile_setup_screen.dart';

/// Sign Up → **Verify your email** → Profile Setup.
///
/// Designers (backend sign-up, [SignupChallenge.role]) use the same screen:
/// Designer Sign Up → Verify your email → "under review" (no sign-in until
/// the team approves the account).
///
/// The account is only created (and signed in) once the emailed code is
/// right. Security rules, enforced by the server and mirrored here:
/// - the code is [AuthConfig.otpLength] digits and expires after
///   [AuthConfig.otpValidFor];
/// - [AuthConfig.otpMaxAttempts] wrong codes discard the sign-up;
/// - a new code needs [AuthConfig.otpResendSeconds] between requests and at
///   most [AuthConfig.otpMaxResends] of them;
/// - the password never reaches this screen and nothing is stored on the
///   phone until the code is verified.
class SignupOtpScreen extends StatefulWidget {
  const SignupOtpScreen({super.key, required this.challenge, this.repository});

  final SignupChallenge challenge;

  /// `null` = the app-wide one from [Services] (mock or API).
  final AuthRepository? repository;

  @override
  State<SignupOtpScreen> createState() => _SignupOtpScreenState();
}

class _SignupOtpScreenState extends State<SignupOtpScreen> {
  AuthRepository get _repository => widget.repository ?? Services.instance.auth;

  bool get _designer => widget.challenge.role == UserRole.designer;
  String get _signupRoute =>
      _designer ? AppRoutes.designerSignup : AppRoutes.signup;

  final _otp = TextEditingController();
  final _focus = FocusNode();
  Timer? _ticker;

  late SignupChallenge _challenge = widget.challenge;
  late DateTime _resendAt = DateTime.now().add(
    const Duration(seconds: AuthConfig.otpResendSeconds),
  );
  DateTime _now = DateTime.now();

  String? _error;
  bool _busy = false;
  bool _resending = false;

  /// The sign-up is gone (too many wrong codes / expired): only "Sign up
  /// again" is left.
  bool _locked = false;

  bool get _complete => _otp.text.length == AuthConfig.otpLength;
  bool get _expired => !_now.isBefore(_challenge.expiresAt);
  int get _resendIn => _resendAt.difference(_now).inSeconds.clamp(0, 999);
  bool get _noResendsLeft => (_challenge.resendsLeft ?? 1) <= 0;
  bool get _canResend =>
      !_locked && !_resending && _resendIn == 0 && !_noResendsLeft;

  @override
  void initState() {
    super.initState();
    // One ticker drives both the resend wait and the expiry countdown.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _otp.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    // No double submits, no checks of a half-typed or expired code.
    if (!_complete || _busy || _locked) return;
    if (_expired) {
      setState(() => _error = 'This code has expired. Request a new one.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_designer) {
        await Services.instance.designerAuth.verifyEmail(
          email: _challenge.email,
          otp: _otp.text,
        );
        if (mounted) context.go(AppRoutes.designerVerification);
        return;
      }
      final user = await _repository.verifySignupOtp(
        email: _challenge.email,
        otp: _otp.text,
      );
      if (!mounted) return;
      // Verified: only now is the account signed in.
      Session.signIn(user);
      context.go(
        AppRoutes.profileSetup,
        extra: ProfileSetupArgs(name: user.fullName, email: user.email),
      );
    } on OtpException catch (e) {
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      _otp.clear();
      setState(() {
        _error = e.message;
        _locked = e.mustRestart;
        _busy = false;
      });
      if (!_locked) {
        _focus.requestFocus();
        SystemChannels.textInput.invokeMethod<void>('TextInput.show');
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not check the code. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    if (!_canResend) return;
    setState(() => _resending = true);
    try {
      final next = _designer
          ? await Services.instance.designerAuth.resendCode(_challenge.email)
          : await _repository.resendSignupOtp(_challenge.email);
      if (!mounted) return;
      _otp.clear();
      setState(() {
        _challenge = next;
        _error = null;
        _now = DateTime.now();
        _resendAt = _now.add(
          const Duration(seconds: AuthConfig.otpResendSeconds),
        );
      });
      _focus.requestFocus();
      _toast('A new code has been sent to your email.');
    } on OtpException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _locked = e.mustRestart;
        // The server refused more codes: stop offering it.
        if (!e.mustRestart) {
          _challenge = SignupChallenge(
            email: _challenge.email,
            fullName: _challenge.fullName,
            expiresAt: _challenge.expiresAt,
            resendsLeft: 0,
            role: _challenge.role,
          );
        }
      });
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not send a new code.');
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  void _toast(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  /// Back to the filled sign-up form (to fix the email or start again).
  void _backToSignup() =>
      context.canPop() ? context.pop() : context.go(_signupRoute);

  @override
  Widget build(BuildContext context) {
    final muted = AppText.body(
      size: 13,
      color: AppColors.textSecondary,
      height: 1.45,
    );
    return Scaffold(
      backgroundColor: AppColors.authBackground,
      body: Stack(
        children: [
          const AuthWaveFooter(height: 204),
          SafeArea(
            child: FitScroll(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AuthBackButton(onPressed: _backToSignup),
                  const SizedBox(height: 6),
                  const StepLabel('Step 3 of 4 · Verify email'),
                  const SizedBox(height: 8),
                  Text(
                    'Verify Your Email',
                    style: AppText.heading(
                      size: 32,
                      color: AppColors.primaryDark,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text.rich(
                    TextSpan(
                      text:
                          'Enter the ${AuthConfig.otpLength}-digit code we '
                          'sent to ',
                      style: muted,
                      children: [
                        TextSpan(
                          text: maskEmail(_challenge.email),
                          style: muted.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const TextSpan(text: '.'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Semantics(
                    button: true,
                    label: 'Wrong email? Change it',
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: _backToSignup,
                      behavior: HitTestBehavior.opaque,
                      child: SizedBox(
                        height: 40,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Wrong email? Change it',
                            style: AppText.body(
                              size: 12,
                              weight: FontWeight.w600,
                              color: AppColors.secondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  OtpBoxes(
                    controller: _otp,
                    focusNode: _focus,
                    // Stays enabled while checking, so the keyboard stays up
                    // after a wrong code (_verify ignores input while busy).
                    enabled: !_locked,
                    hasError: _error != null,
                    onChanged: (_) {
                      if (_error != null && !_locked) {
                        setState(() => _error = null);
                      } else {
                        setState(() {});
                      }
                    },
                    onCompleted: _verify,
                  ),
                  const SizedBox(height: 12),
                  _StatusLine(
                    error: _error,
                    locked: _locked,
                    expired: _expired,
                    expiresIn: _challenge.expiresAt.difference(_now),
                  ),
                  const SizedBox(height: 20),
                  if (_locked)
                    AppButton(
                      label: 'Sign Up Again',
                      iconAsset: AppIcons.arrowRight,
                      onPressed: () => context.go(_signupRoute),
                    )
                  else
                    AppButton(
                      label: 'Verify & Continue',
                      iconAsset: AppIcons.arrowRight,
                      loading: _busy,
                      onPressed: _complete && !_busy && !_expired
                          ? _verify
                          : null,
                    ),
                  const SizedBox(height: 14),
                  if (!_locked)
                    Center(
                      child: _ResendLine(
                        canResend: _canResend,
                        busy: _resending,
                        secondsLeft: _resendIn,
                        noneLeft: _noResendsLeft,
                        onResend: _resend,
                      ),
                    ),
                  if (!_locked) ...[
                    const SizedBox(height: 14),
                    // Mock data only; hidden with the real backend.
                    DemoOtpHint(
                      onFill: (code) {
                        _otp.text = code;
                        setState(() => _error = null);
                        _verify();
                      },
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppIcon(
                        AppIcons.lock,
                        size: 14,
                        color: AppColors.textHint,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Never share this code. Flaunze will never ask '
                          'for it by phone, chat or email.',
                          style: AppText.body(
                            size: 11,
                            color: AppColors.textHint,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "r****n@example.com": enough to recognise, not enough to read off the
/// screen in full.
String maskEmail(String email) {
  final at = email.indexOf('@');
  if (at <= 0) return email;
  final name = email.substring(0, at);
  final domain = email.substring(at);
  if (name.length <= 2) return '${name[0]}*$domain';
  return '${name[0]}${'*' * (name.length - 2).clamp(1, 6)}'
      '${name[name.length - 1]}$domain';
}

/// Error, lockout, or the expiry countdown under the boxes.
class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.error,
    required this.locked,
    required this.expired,
    required this.expiresIn,
  });

  final String? error;
  final bool locked;
  final bool expired;
  final Duration expiresIn;

  @override
  Widget build(BuildContext context) {
    final (text, color) = switch (error) {
      final e? => (e, AppColors.error),
      _ when expired => (
        'This code has expired. Request a new one.',
        AppColors.error,
      ),
      _ => ('Code expires in ${_mmss(expiresIn)}', AppColors.textSecondary),
    };
    return Semantics(
      liveRegion: error != null || locked,
      child: Text(
        text,
        style: AppText.body(
          size: 12,
          weight: color == AppColors.error ? FontWeight.w600 : FontWeight.w400,
          color: color,
        ),
      ),
    );
  }

  static String _mmss(Duration d) {
    final s = d.isNegative ? 0 : d.inSeconds;
    return '${(s ~/ 60).toString().padLeft(2, '0')}:'
        '${(s % 60).toString().padLeft(2, '0')}';
  }
}

/// "Didn't get it? Resend code" with its wait time.
class _ResendLine extends StatelessWidget {
  const _ResendLine({
    required this.canResend,
    required this.busy,
    required this.secondsLeft,
    required this.noneLeft,
    required this.onResend,
  });

  final bool canResend;
  final bool busy;
  final int secondsLeft;
  final bool noneLeft;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    final base = AppText.body(size: 12, color: AppColors.textSecondary);
    final String action;
    if (noneLeft) {
      action = 'No more codes can be sent';
    } else if (busy) {
      action = 'Sending…';
    } else if (secondsLeft > 0) {
      action = 'Resend code in 00:${secondsLeft.toString().padLeft(2, '0')}';
    } else {
      action = 'Resend code';
    }
    return Semantics(
      button: canResend,
      label: "Didn't get the code? $action",
      excludeSemantics: true,
      child: GestureDetector(
        onTap: canResend ? onResend : null,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 48,
          child: Center(
            child: Text.rich(
              TextSpan(
                text: "Didn't get the code? ",
                style: base,
                children: [
                  TextSpan(
                    text: action,
                    style: base.copyWith(
                      fontWeight: FontWeight.w700,
                      color: canResend
                          ? AppColors.secondary
                          : AppColors.textHint,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
