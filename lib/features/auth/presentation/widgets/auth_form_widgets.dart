import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/widgets/app_icon.dart';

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
              color: AppColors.forest,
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
      color: AppColors.gold,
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
        child: AppIcon(
          obscured ? AppIcons.eyeOff : AppIcons.eye,
          size: size,
          color: AppColors.mutedGrey,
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
  });

  final String label;
  final String hint;
  final String iconAsset;
  final TextEditingController? controller;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final TextInputType? keyboardType;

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
            color: AppColors.inkSoft,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              AppIcon(iconAsset, size: 16, color: AppColors.mutedGrey),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: controller,
                  obscureText: obscure,
                  keyboardType: keyboardType,
                  style: AppText.body(size: 13, color: AppColors.forest),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: hint,
                    hintStyle: AppText.body(
                      size: 13,
                      color: AppColors.mutedGrey,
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
  });

  final String label;
  final String hint;
  final String iconAsset;
  final TextEditingController? controller;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          AppIcon(iconAsset, size: 18, color: AppColors.mutedWarm),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: AppText.body(
                    size: 10,
                    weight: FontWeight.w500,
                    color: AppColors.mutedWarm,
                  ),
                ),
                const SizedBox(height: 2),
                SizedBox(
                  height: 18,
                  child: TextField(
                    controller: controller,
                    obscureText: obscure,
                    keyboardType: keyboardType,
                    style: AppText.body(size: 13, color: AppColors.forest),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      hintText: hint,
                      hintStyle: AppText.body(
                        size: 13,
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                ),
              ],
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
    this.color = AppColors.forest,
    this.fillColor = Colors.transparent,
  });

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
      child: GestureDetector(
        onTap: () => onChanged(!value),
        behavior: HitTestBehavior.opaque,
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
              ? AppIcon(tickAsset, size: tickSize, color: Colors.white)
              : null,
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
      child: Divider(height: 1, thickness: 1, color: AppColors.border),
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
class GoogleButton extends StatelessWidget {
  const GoogleButton({
    super.key,
    required this.onPressed,
    this.height = 48,
    this.radius = 24,
    this.iconSize = 18,
    this.fontSize = 13,
  });

  final VoidCallback onPressed;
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
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: shape,
          border: Border.all(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: shape,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(AppIcons.google, size: iconSize, color: AppColors.forest),
              const SizedBox(width: 10),
              Text(
                'Continue with Google',
                style: AppText.body(
                  size: fontSize,
                  weight: FontWeight.w600,
                  color: AppColors.forest,
                ),
              ),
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
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text.rich(
          TextSpan(
            text: '$prompt ',
            style: AppText.body(size: size, color: AppColors.mutedWarm),
            children: [
              TextSpan(
                text: action,
                style: AppText.body(
                  size: size,
                  weight: FontWeight.w600,
                  color: AppColors.gold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
