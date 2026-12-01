import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/session/session.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/fit_scroll.dart';
import '../../../../core/widgets/responsive.dart';
import '../../../../core/constants/app_images.dart';

/// Shared frame for the three password-recovery screens: back link, soft
/// colour blobs, botanical leaf, illustration and an optional handwritten-style
/// tagline. [child] is the screen content.
class RecoveryScaffold extends StatelessWidget {
  const RecoveryScaffold({
    super.key,
    required this.child,
    this.showLeaf = true,
    this.showIllustration = true,
    this.showBlobs = true,
    this.background,
    this.topBlob = false,
    this.tagline,
    this.onBack,
  });

  final Widget child;

  /// Hanging botanical leaf at the top right.
  final bool showLeaf;

  /// Bottom-right girl illustration.
  final bool showIllustration;

  /// Soft green glow bottom right.
  final bool showBlobs;

  /// Replaces the default artwork (used by screens with their own backdrop).
  final Widget? background;

  /// Sand-coloured glow behind the top right corner (used when no leaf).
  final bool topBlob;

  /// Script-style line at the bottom left, e.g. "Fashion Begins with You".
  final String? tagline;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.authBackground,
      body: Stack(
        children: [
          if (topBlob)
            const Positioned(
              top: 38,
              right: -74,
              child: _SoftBlob(
                width: 220,
                height: 320,
                color: AppColors.border,
                center: Alignment(-0.2, -0.2),
                radius: 233,
              ),
            ),
          if (background != null) Positioned.fill(child: background!),
          if (showBlobs)
            const Positioned(
              bottom: -44,
              right: -59,
              child: _SoftBlob(
                width: 260,
                height: 190,
                color: AppColors.primaryLight,
                center: Alignment(0.2, 0),
                radius: 183,
              ),
            ),
          if (showLeaf) const _HangingLeaf(),
          if (showIllustration)
            const Positioned(
              right: -14,
              bottom: -12,
              child: IgnorePointer(child: _Illustration()),
            ),
          if (tagline != null)
            Positioned(left: 24, bottom: 34, child: _Tagline(tagline!)),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 11, 20, 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _BackLink(onTap: onBack ?? () => context.pop()),
                  ),
                ),
                Expanded(
                  child: FitScroll(
                    child: ResponsiveCenter(maxWidth: 520, child: child),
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

class _BackLink extends StatelessWidget {
  const _BackLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Back',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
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
    );
  }
}

class _SoftBlob extends StatelessWidget {
  const _SoftBlob({
    required this.width,
    required this.height,
    required this.color,
    required this.center,
    required this.radius,
  });

  final double width;
  final double height;
  final Color color;
  final Alignment center;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(math.min(width, height) / 1.4),
          gradient: RadialGradient(
            center: center,
            radius: radius / math.min(width, height),
            colors: [color, color.withValues(alpha: 0)],
            stops: const [0, 0.72],
          ),
        ),
      ),
    );
  }
}

class _HangingLeaf extends StatelessWidget {
  const _HangingLeaf();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 48,
      right: -10,
      child: IgnorePointer(
        child: Transform.scale(
          scaleY: -1,
          child: Transform.rotate(
            angle: 176.59 * math.pi / 180,
            child: Image.asset(
              AppImages.authLeaf,
              width: 79,
              height: 250,
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    );
  }
}

class _Illustration extends StatelessWidget {
  const _Illustration();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      AppImages.authIllustration,
      width: 164,
      height: 235,
      fit: BoxFit.cover,
    );
  }
}

class _Tagline extends StatelessWidget {
  const _Tagline(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    // Figma uses Dancing Script here; the app is limited to Playfair + Montserrat,
    // so the accent line is Playfair italic.
    return IgnorePointer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Transform.rotate(
            angle: -4 * math.pi / 180,
            alignment: Alignment.centerLeft,
            child: Text(
              text,
              style: AppText.heading(
                size: 20,
                weight: FontWeight.w700,
                color: AppColors.primary,
                height: 1.3,
              ).copyWith(fontStyle: FontStyle.italic),
            ),
          ),
          const SizedBox(height: 10),
          Container(width: 46, height: 2, color: AppColors.secondaryFill),
        ],
      ),
    );
  }
}

/// Small caps label above headings: "RESET PASSWORD".
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.align = TextAlign.start});

  final String text;
  final TextAlign align;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    textAlign: align,
    style: AppText.body(
      size: 11,
      weight: FontWeight.w700,
      color: AppColors.textSecondary,
      letterSpacing: 1.54,
    ),
  );
}

/// Bold Playfair page heading.
class RecoveryHeading extends StatelessWidget {
  const RecoveryHeading(
    this.text, {
    super.key,
    this.size = 34,
    this.height = 1.18,
    this.align = TextAlign.start,
  });

  final String text;
  final double size;
  final double height;
  final TextAlign align;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: AppText.heading(
      size: size,
      weight: FontWeight.w700,
      color: AppColors.primary,
      height: height,
    ),
  );
}

/// Dark green pill button; shows a spinner while [loading].
class RecoveryButton extends StatelessWidget {
  const RecoveryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Opacity(
      opacity: onPressed == null ? 0.55 : 1,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          height: 50,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(28),
          ),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(28),
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.authBackground,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: AppText.body(
                            size: 15.5,
                            weight: FontWeight.w700,
                            color: AppColors.authBackground,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const AppIcon(
                          AppIcons.arrowRight,
                          size: 18,
                          color: AppColors.authBackground,
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "← Back to Login" link.
class BackToLoginLink extends StatelessWidget {
  const BackToLoginLink({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => context.go(AppRoutes.loginFor(Session.role)),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIcon(
                AppIcons.arrowLeft,
                size: 17,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Back to Login',
                style: AppText.body(
                  size: 14,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rounded input with a leading icon, used by the recovery screens.
/// Pass [onToggleObscure] to get a show/hide eye.
class RecoveryField extends StatelessWidget {
  const RecoveryField({
    super.key,
    required this.controller,
    required this.hint,
    required this.iconAsset,
    this.obscure = false,
    this.onToggleObscure,
    this.iconInCircle = false,
    this.height = 54,
    this.keyboardType,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.autofillHints,
  });

  final TextEditingController controller;
  final String hint;
  final String iconAsset;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final bool iconInCircle;
  final double height;
  final TextInputType? keyboardType;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    final icon = AppIcon(
      iconAsset,
      size: iconInCircle ? 16 : 18,
      color: AppColors.primary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.authBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: hasError ? AppColors.error : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              if (iconInCircle)
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: icon,
                )
              else
                icon,
              SizedBox(width: iconInCircle ? 10 : 12),
              Expanded(
                child: TextField(
                  controller: controller,
                  obscureText: obscure,
                  keyboardType: keyboardType,
                  textInputAction: textInputAction,
                  autofillHints: autofillHints,
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                  style: AppText.body(size: 13.5, color: AppColors.primary),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: hint,
                    hintStyle: AppText.body(
                      size: 13.5,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
              ),
              if (onToggleObscure != null)
                InkResponse(
                  onTap: onToggleObscure,
                  radius: 20,
                  child: Semantics(
                    button: true,
                    label: obscure ? 'Show password' : 'Hide password',
                    child: AppIcon(
                      obscure ? AppIcons.eyeOff : AppIcons.eye,
                      size: 19,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 6, top: 6),
            child: Text(
              errorText!,
              style: AppText.body(size: 11.5, color: AppColors.error),
            ),
          ),
      ],
    );
  }
}
