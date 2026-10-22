import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_logo.dart';
import '../../../shell/presentation/widgets/designer_top_bar.dart';

/// "‹ Back" on the left and, optionally, the logo centred
/// (notification settings, delete account).
class SettingsHeader extends StatelessWidget {
  const SettingsHeader({
    super.key,
    required this.onBack,
    required this.color,
    this.showLogo = false,
  });

  final VoidCallback onBack;
  final Color color;
  final bool showLogo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
      child: SizedBox(
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: DesignerBackLink(onTap: onBack, color: color),
            ),
            // Wordmark only: the tagline does not fit the 48 px bar.
            if (showLogo) AppLogo.inline(subtitle: ''),
          ],
        ),
      ),
    );
  }
}

/// Page title + subtitle used by every settings page.
class SettingsTitle extends StatelessWidget {
  const SettingsTitle({
    super.key,
    required this.title,
    required this.subtitle,
    required this.titleColor,
    required this.subtitleColor,
    this.titleSize = 32,
    this.subtitleSize = 13,
  });

  final String title;
  final String subtitle;
  final Color titleColor;
  final Color subtitleColor;
  final double titleSize;
  final double subtitleSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppText.heading(
            size: titleSize,
            weight: FontWeight.w700,
            color: titleColor,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: AppText.body(
            size: subtitleSize,
            color: subtitleColor,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

/// Round icon on a tinted circle.
class IconDot extends StatelessWidget {
  const IconDot({
    super.key,
    required this.icon,
    required this.size,
    required this.iconSize,
    required this.background,
    required this.color,
  });

  final String icon;
  final double size;
  final double iconSize;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Center(
        child: AppIcon(icon, size: iconSize, color: color),
      ),
    );
  }
}

/// 44 × 24 switch from the notification settings design.
class SettingsSwitch extends StatelessWidget {
  const SettingsSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: label,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 44,
          height: 24,
          padding: const EdgeInsets.all(2),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: value ? AppColors.primary : AppColors.borderStrong,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-width pill button with a spinner while [loading]; dimmed and
/// inactive when [onPressed] is null.
class SettingsButton extends StatelessWidget {
  const SettingsButton({
    super.key,
    required this.label,
    required this.color,
    required this.onPressed,
    this.loading = false,
    this.height = 50,
    this.icon,
  });

  final String label;
  final Color color;
  final VoidCallback? onPressed;
  final bool loading;
  final double height;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Opacity(
      opacity: onPressed == null && !loading ? 0.5 : 1,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(height / 2),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(height / 2),
          child: SizedBox(
            height: height,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.surface,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          AppIcon(icon!, size: 16, color: AppColors.onPrimary),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          label,
                          style: AppText.body(
                            size: 15,
                            weight: FontWeight.w700,
                            color: AppColors.surface,
                          ),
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

/// Pops the current page, or goes to [fallback] when there is nothing to pop
/// (opened from a deep link).
void popOr(BuildContext context, void Function() fallback) {
  if (context.canPop()) {
    context.pop();
  } else {
    fallback();
  }
}
