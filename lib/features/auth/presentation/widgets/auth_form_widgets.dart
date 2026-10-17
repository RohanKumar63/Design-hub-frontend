import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/soon_badge.dart';
import '../../../../core/widgets/tap_target.dart';

/// Back arrow used at the top of auth screens.
class AuthBackButton extends StatelessWidget {
  const AuthBackButton({super.key, required this.onPressed, this.size = 20});

  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onPressed,
      radius: 24,
      child: Semantics(
        button: true,
        label: 'Back',
        child: SizedBox(
          width: 48,
          height: 48,
          child: Align(
            alignment: Alignment.centerLeft,
            child: AppIcon(
              AppIcons.arrowLeft,
              size: size,
              color: AppColors.primaryDark,
            ),
          ),
        ),
      ),
    );
  }
}

/// "STEP 2 OF 4" style caption.
class StepLabel extends StatelessWidget {
  const StepLabel(this.text, {super.key, this.size = 11});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: AppText.body(
      size: size,
      weight: FontWeight.w600,
      color: AppColors.secondary,
    ),
  );
}

/// Eye icon that toggles password visibility.
class PasswordToggle extends StatelessWidget {
  const PasswordToggle({
    super.key,
    required this.obscured,
    required this.onToggle,
    this.size = 16,
  });

  final bool obscured;
  final VoidCallback onToggle;
  final double size;

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onToggle,
      radius: 20,
      child: Semantics(
        button: true,
        label: obscured ? 'Show password' : 'Hide password',
        child: MinTapArea(
          child: AppIcon(
            obscured ? AppIcons.eyeOff : AppIcons.eye,
            size: size,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Field with the label above the box (login screen style).
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.hint,
    required this.iconAsset,
    this.controller,
    this.obscure = false,
    this.onToggleObscure,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.autofillHints,
  });

  final String label;
  final String hint;
  final String iconAsset;
  final TextEditingController? controller;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final TextInputType? keyboardType;

  /// Keyboard action key: `next` moves to the following field, `done` on
  /// the last field (with [onSubmitted]) sends the form.
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppText.body(
            size: 12,
            weight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          // Grows with large system text instead of clipping it.
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              AppIcon(iconAsset, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: controller,
                  obscureText: obscure,
                  keyboardType: keyboardType,
                  textInputAction: textInputAction,
                  onSubmitted: onSubmitted,
                  autofillHints: autofillHints,
                  style: AppText.body(size: 13, color: AppColors.primaryDark),
                  decoration: InputDecoration(
                    isDense: true,
                    // The field itself is the full 48 px tap target.
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    border: InputBorder.none,
                    hintText: hint,
                    hintStyle: AppText.body(
                      size: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              if (onToggleObscure != null)
                PasswordToggle(obscured: obscure, onToggle: onToggleObscure!),
            ],
          ),
        ),
      ],
    );
  }
}

/// Field with a small uppercase caption inside the box (sign-up screen style).
class StackedField extends StatelessWidget {
  const StackedField({
    super.key,
    required this.label,
    required this.hint,
    required this.iconAsset,
    this.controller,
    this.obscure = false,
    this.onToggleObscure,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.autofillHints,
  });

  final String label;
  final String hint;
  final String iconAsset;
  final TextEditingController? controller;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final TextInputType? keyboardType;

  /// Keyboard action key: `next` moves to the following field, `done` on
  /// the last field (with [onSubmitted]) sends the form.
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    final caption = AppText.body(
      size: 10,
      weight: FontWeight.w500,
      color: AppColors.textHint,
    );
    // The caption is the field's own label, so the whole box is the input:
    // a tap anywhere focuses it and it grows with large system text.
    return Container(
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.only(left: 16, right: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          AppIcon(iconAsset, size: 18, color: AppColors.textHint),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: obscure,
              keyboardType: keyboardType,
              textInputAction: textInputAction,
              onSubmitted: onSubmitted,
              autofillHints: autofillHints,
              style: AppText.body(size: 13, color: AppColors.primaryDark),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.only(top: 8, bottom: 10),
                border: InputBorder.none,
                labelText: label.toUpperCase(),
                labelStyle: caption,
                floatingLabelStyle: caption,
                floatingLabelBehavior: FloatingLabelBehavior.always,
                hintText: hint,
                // Was the same colour as typed text, so an empty field
                // looked filled in.
                hintStyle: AppText.body(size: 13, color: AppColors.textHint),
              ),
            ),
          ),
          if (onToggleObscure != null)
            PasswordToggle(
              obscured: obscure,
              onToggle: onToggleObscure!,
              size: 18,
            ),
        ],
      ),
    );
  }
}

/// Small square checkbox (forest fill + white tick when checked).
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 18,
    this.tickAsset = AppIcons.check,
    this.tickSize = 10,
    this.color = AppColors.primary,
    this.fillColor = Colors.transparent,
    this.semanticLabel,
  });

  /// What ticking it means, for screen readers ("Accept the terms").
  final String? semanticLabel;

  final bool value;

  /// Border and checked fill.
  final Color color;

  /// Box fill while unchecked.
  final Color fillColor;
  final ValueChanged<bool> onChanged;
  final double size;
  final String tickAsset;
  final double tickSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      label: semanticLabel,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        behavior: HitTestBehavior.opaque,
        child: MinTapArea(
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: value ? color : fillColor,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: color, width: 1.2),
            ),
            child: value
                ? AppIcon(tickAsset, size: tickSize, color: AppColors.onPrimary)
                : null,
          ),
        ),
      ),
    );
  }
}

/// "—— or ——" separator.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key, required this.textStyle});

  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    const line = Expanded(
      child: Divider(height: 1, thickness: 1, color: AppColors.divider),
    );
    return Row(
      children: [
        line,
        const SizedBox(width: 8),
        Text('or', style: textStyle),
        const SizedBox(width: 8),
        line,
      ],
    );
  }
}

/// White "Continue with Google" button.
/// TODO(confirm): Figma uses a placeholder circle-x icon instead of the Google logo.
///
/// Google sign-in is not built yet: without [onPressed] the button is dimmed
/// with a "Soon" tag and says so when tapped.
class GoogleButton extends StatelessWidget {
  const GoogleButton({
    super.key,
    this.onPressed,
    this.height = 48,
    this.radius = 24,
    this.iconSize = 18,
    this.fontSize = 13,
  });

  final VoidCallback? onPressed;
  final double height;
  final double radius;
  final double iconSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return Material(
      color: Colors.transparent,
      child: Ink(
        // The 1 px border sits inside; the tappable part keeps [height].
        height: height + 2,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: shape,
          border: Border.all(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onPressed ?? () => showComingSoon(context, 'Google sign-in'),
          borderRadius: shape,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Opacity(
                opacity: onPressed == null ? 0.6 : 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      AppIcons.google,
                      size: iconSize,
                      color: AppColors.primaryDark,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Continue with Google',
                      style: AppText.body(
                        size: fontSize,
                        weight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),
              if (onPressed == null) ...[
                const SizedBox(width: 8),
                const SoonBadge(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "Already have an account? Log In" style line.
class AuthSwitchPrompt extends StatelessWidget {
  const AuthSwitchPrompt({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
    this.size = 12,
  });

  final String prompt;
  final String action;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: MinTapArea(
        minWidth: 0,
        child: Text.rich(
          TextSpan(
            text: '$prompt ',
            style: AppText.body(size: size, color: AppColors.textHint),
            children: [
              TextSpan(
                text: action,
                style: AppText.body(
                  size: size,
                  weight: FontWeight.w600,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
