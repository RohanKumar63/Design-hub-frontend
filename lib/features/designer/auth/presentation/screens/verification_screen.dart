import '../../../../../core/utils/contact_launcher.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_logo.dart';
import '../../../../../core/widgets/fit_scroll.dart';
import '../../../../auth/presentation/widgets/auth_decorations.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/session/user_role.dart';
import '../../../../auth/domain/auth_repository.dart';
import '../../domain/designer_auth_repository.dart';

enum _StepState { done, current, locked }

class _Step {
  const _Step(this.title, this.subtitle);

  final String title;
  final String subtitle;
}

/// DESIGNER section: verification status, after sign up and whenever a
/// designer whose account is not approved yet logs in.
/// - under review: Figma 256:1359
/// - approved: Figma 360:443
///
/// Coming from login ([PendingDesignerLogin] set), Check Status logs in
/// again: once approved the designer is signed in and "Set Up Your Store"
/// goes to store setup (first time) or the dashboard.
class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerAuthRepository? repository;

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  DesignerAuthRepository get _repository =>
      widget.repository ?? Services.instance.designerAuth;

  /// From login the answer is already known: still under review.
  late Future<VerificationStatus> _status = PendingDesignerLogin.value != null
      ? Future.value(VerificationStatus.underReview)
      : _repository.loadVerificationStatus();

  static const _steps = [
    _Step('Submitted', 'Details saved'),
    _Step('Under Review', 'Verifying details'),
    _Step('Get Access', 'Unlock bookings'),
  ];

  static List<_StepState> _statesFor(VerificationStatus status) =>
      switch (status) {
        VerificationStatus.underReview => const [
          _StepState.done,
          _StepState.current,
          _StepState.locked,
        ],
        VerificationStatus.approved => const [
          _StepState.done,
          _StepState.done,
          _StepState.done,
        ],
      };

  bool _checking = false;

  void _retry() =>
      setState(() => _status = _repository.loadVerificationStatus());

  void _onPrimary(VerificationStatus status) {
    switch (status) {
      case VerificationStatus.underReview:
        _checkStatus();
      case VerificationStatus.approved:
        _continue();
    }
  }

  /// Approved: a signed-in designer goes to store setup the first time,
  /// else the dashboard; straight after sign-up, to store setup.
  Future<void> _continue() async {
    if (!Session.isSignedIn || Session.role != UserRole.designer) {
      context.go(AppRoutes.storeBasicInfo);
      return;
    }
    final setup = await Services.instance.storeSetup.needsSetup().catchError(
      (_) => false,
    );
    if (!mounted) return;
    context.go(setup ? AppRoutes.storeBasicInfo : AppRoutes.designerHome);
  }

  void _leave() {
    PendingDesignerLogin.clear();
    context.go(AppRoutes.designerLogin);
  }

  /// Logs in again with the details from the login screen: refused =
  /// still under review; let in = approved and signed in.
  Future<VerificationStatus> _recheckByLogin(
    ({String email, String password}) login,
  ) async {
    try {
      final user = await Services.instance.auth.login(
        email: login.email,
        password: login.password,
        role: UserRole.designer,
      );
      Session.signIn(user);
      PendingDesignerLogin.clear();
      return VerificationStatus.approved;
    } on AccountUnderReviewException {
      return VerificationStatus.underReview;
    }
  }

  /// "Check Status": asks again; once approved the page switches to the
  /// verified state (Figma 360:443) in place.
  Future<void> _checkStatus() async {
    setState(() => _checking = true);
    try {
      final login = PendingDesignerLogin.value;
      final status = login != null
          ? await _recheckByLogin(login)
          : await _repository.loadVerificationStatus();
      if (!mounted) return;
      if (status == VerificationStatus.approved) {
        setState(() => _status = Future.value(status));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your profile is still under review')),
        );
      }
    } on AuthException catch (e) {
      // e.g. the account was rejected or the password changed meanwhile.
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not check status. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  /// Opens the mail app to the support address the admin set.
  Future<void> _contactSupport() async {
    String email;
    try {
      email = (await Services.instance.support.loadSupportContent()).email;
    } catch (_) {
      email = '';
    }
    final ok =
        email.isNotEmpty &&
        await const UrlContactLauncher().email(
          email,
          subject: 'Store verification',
        );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              email.isEmpty
                  ? 'Could not reach support. Try again.'
                  : 'No mail app found. Write to $email',
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned(
            top: -40,
            right: -60,
            child: IgnorePointer(
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.2, -0.2),
                    radius: 0.85,
                    colors: [
                      AppColors.surfaceVariant,
                      AppColors.surfaceVariant.withValues(alpha: 0),
                    ],
                    stops: [0, 0.7],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: FutureBuilder<VerificationStatus>(
              future: _status,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Could not load your verification status.',
                          style: AppText.body(
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        TextButton(
                          onPressed: _retry,
                          child: Text(
                            'Retry',
                            style: AppText.body(
                              size: 14,
                              weight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return _Content(
                  status: snapshot.requireData,
                  steps: _steps,
                  states: _statesFor(snapshot.requireData),
                  checking: _checking,
                  onBack: _leave,
                  onPrimary: () => _onPrimary(snapshot.requireData),
                  onContactSupport: _contactSupport,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.status,
    required this.steps,
    required this.states,
    required this.checking,
    required this.onBack,
    required this.onPrimary,
    required this.onContactSupport,
  });

  final VerificationStatus status;
  final List<_Step> steps;
  final List<_StepState> states;
  final bool checking;
  final VoidCallback onBack;
  final VoidCallback onPrimary;
  final VoidCallback onContactSupport;

  @override
  Widget build(BuildContext context) {
    final approved = status == VerificationStatus.approved;
    final primaryLabel = approved ? 'Set Up Your Store' : 'Check Status';
    // The wave artwork scrolls with the page and sits under the button.
    return FitScroll(
      child: Stack(
        children: [
          const AuthWaveFooter(height: 173),
          Padding(
            padding: const EdgeInsets.only(bottom: 150),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: onBack,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const AppIcon(
                              AppIcons.chevronLeft,
                              size: 20,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Back',
                              style: AppText.body(
                                size: 15,
                                weight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                AppLogo.medium(),
                const SizedBox(height: 6),
                const _StatusIllustration(),
                const SizedBox(height: 14),
                Text.rich(
                  TextSpan(
                    style: AppText.heading(
                      size: 27,
                      weight: FontWeight.w700,
                      color: AppColors.primary,
                      height: 34 / 27,
                    ),
                    children: const [
                      TextSpan(text: 'Verification '),
                      TextSpan(
                        text: 'Submitted!',
                        style: TextStyle(color: AppColors.secondary),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'Thank you for joining Flaunze as a designer. '
                    'Your profile is now under review by our team.',
                    textAlign: TextAlign.center,
                    style: AppText.body(
                      size: 13.5,
                      color: AppColors.textSecondary,
                      height: 20 / 13.5,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: _InfoCard(
                    icon: AppIcons.mail,
                    title: "We'll keep you updated",
                    body: "You'll receive an email once verified. Usually takes 1–2 business days.",
                  ),
                ),
                const SizedBox(height: 16),
                const _ProcessDivider(),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < steps.length; i++)
                        Expanded(
                          child: _StepColumn(step: steps[i], state: states[i]),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _InfoCard(
                    icon: AppIcons.shieldCheck,
                    title: 'Need help?',
                    body: 'If you have questions, reach out to our team.',
                    action: 'Contact Support',
                    onAction: onContactSupport,
                  ),
                ),
                const SizedBox(height: 22),
                Padding(
                  padding: const EdgeInsets.fromLTRB(30, 0, 30, 0),
                  child: AppButton(
                    label: primaryLabel,
                    // Only the approved button carries an arrow.
                    iconAsset: approved ? AppIcons.arrowRight : null,
                    loading: checking,
                    height: 45,
                    radius: 28,
                    gap: 10,
                    background: AppColors.primary,
                    labelStyle: AppText.body(
                      size: 15.5,
                      weight: FontWeight.w700,
                      color: AppColors.background,
                    ),
                    onPressed: onPrimary,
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

/// Document in a soft circle with eight gold rays and a check badge.
class _StatusIllustration extends StatelessWidget {
  const _StatusIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 128,
      height: 128,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                radius: 0.707,
                colors: [
                  AppColors.primaryLight,
                  AppColors.primaryLight,
                  AppColors.primaryLight.withValues(alpha: 0),
                ],
                stops: [0, 0.62, 0.72],
              ),
            ),
          ),
          CustomPaint(size: const Size(128, 128), painter: _RaysPainter()),
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  blurRadius: 9,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Center(
              child: AppIcon(
                AppIcons.fileText,
                size: 34,
                color: AppColors.primary,
              ),
            ),
          ),
          Positioned(
            right: 4,
            bottom: 4,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.secondary,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.background, width: 3),
              ),
              child: const Center(
                child: AppIcon(
                  AppIcons.check,
                  size: 16,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.secondaryFill.withValues(alpha: 0.55)
      ..strokeWidth = 2;
    final center = size.center(Offset.zero);
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final dir = Offset(math.sin(angle), -math.cos(angle));
      canvas.drawLine(center + dir * 47, center + dir * 57, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.onAction,
  });

  final String icon;
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: AppIcon(icon, size: 19, color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.body(
                    size: 13.5,
                    weight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: AppText.body(
                    size: 12,
                    color: AppColors.textSecondary,
                    height: 17 / 12,
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(height: 1),
                  GestureDetector(
                    onTap: onAction,
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          action!,
                          style: AppText.body(
                            size: 12.5,
                            weight: FontWeight.w700,
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const AppIcon(
                          AppIcons.arrowRight,
                          size: 13,
                          color: AppColors.secondary,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProcessDivider extends StatelessWidget {
  const _ProcessDivider();

  @override
  Widget build(BuildContext context) {
    const line = Expanded(
      child: Divider(height: 1, thickness: 1, color: AppColors.divider),
    );
    return Row(
      children: [
        line,
        const SizedBox(width: 10),
        Text(
          'VERIFICATION PROCESS',
          style: AppText.body(
            size: 11,
            weight: FontWeight.w700,
            color: AppColors.secondary,
            letterSpacing: 1.32,
          ),
        ),
        const SizedBox(width: 10),
        line,
      ],
    );
  }
}

class _StepColumn extends StatelessWidget {
  const _StepColumn({required this.step, required this.state});

  final _Step step;
  final _StepState state;

  @override
  Widget build(BuildContext context) {
    final circle = switch (state) {
      _StepState.done => Container(
        width: 52,
        height: 52,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
        child: const Center(
          child: AppIcon(AppIcons.check, size: 24, color: AppColors.onPrimary),
        ),
      ),
      _StepState.current => Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          color: AppColors.warningBg,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.secondaryLight),
        ),
        child: const Center(
          child: AppIcon(AppIcons.clock, size: 22, color: AppColors.secondary),
        ),
      ),
      _StepState.locked => Container(
        width: 52,
        height: 52,
        decoration: const BoxDecoration(
          color: AppColors.primaryLight,
          shape: BoxShape.circle,
        ),
        child: const Center(
          child: AppIcon(AppIcons.house, size: 22, color: AppColors.textHint),
        ),
      ),
    };
    return Column(
      children: [
        circle,
        const SizedBox(height: 8),
        Text(
          step.title,
          textAlign: TextAlign.center,
          style: AppText.body(
            size: 12.5,
            weight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          step.subtitle,
          textAlign: TextAlign.center,
          style: AppText.body(
            size: 10.5,
            color: AppColors.textSecondary,
            height: 14 / 10.5,
          ),
        ),
      ],
    );
  }
}
