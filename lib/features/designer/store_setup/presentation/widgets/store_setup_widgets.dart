import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_logo.dart';

/// The two store-setup screens differ slightly in Figma (sizes and greens);
/// each has a preset so the shared widgets stay one implementation.
class StoreSetupLook {
  const StoreSetupLook({
    required this.background,
    required this.ink,
    required this.muted,
    required this.titleSize,
    required this.subtitleSize,
    required this.backShowsLabel,
    required this.skipUnderlined,
    required this.idleStepFill,
    required this.idleStepText,
    required this.idleLine,
    this.idleLabel,
    this.inlineLogo = false,
    this.showSkip = true,
    this.circleSize = 28,
  });

  final Color background;
  final Color ink;
  final Color muted;
  final double titleSize;
  final double subtitleSize;

  /// Services screen shows "‹ Back"; the basic-info screen only a chevron.
  final bool backShowsLabel;
  final bool skipUnderlined;
  final Color idleStepFill;
  final Color idleStepText;
  final Color idleLine;

  /// Colour of labels under steps that are not current (defaults to
  /// [idleStepText]).
  final Color? idleLabel;

  /// Logo sits between Back and Skip (portfolio / preview frames).
  final bool inlineLogo;
  final bool showSkip;
  final double circleSize;

  /// Step 1 (Figma 55:1696).
  static const StoreSetupLook basic = StoreSetupLook(
    background: AppColors.background,
    ink: AppColors.textPrimary,
    muted: AppColors.textSecondary,
    titleSize: 32,
    subtitleSize: 14,
    backShowsLabel: false,
    skipUnderlined: false,
    idleStepFill: AppColors.primaryLight,
    idleStepText: AppColors.textSecondary,
    idleLine: AppColors.primaryLight,
  );

  /// Step 2 (Figma 55:1824).
  static const StoreSetupLook services = StoreSetupLook(
    background: AppColors.background,
    ink: AppColors.primary,
    muted: AppColors.textSecondary,
    titleSize: 28,
    subtitleSize: 13,
    backShowsLabel: true,
    skipUnderlined: true,
    idleStepFill: AppColors.border,
    idleStepText: AppColors.textSecondary,
    idleLine: AppColors.border,
  );

  /// Step 3 (Figma 56:4).
  static const StoreSetupLook portfolio = StoreSetupLook(
    background: AppColors.background,
    ink: AppColors.primary,
    muted: AppColors.textSecondary,
    titleSize: 28,
    subtitleSize: 13,
    backShowsLabel: true,
    skipUnderlined: false,
    idleStepFill: AppColors.primaryLight,
    idleStepText: AppColors.textDisabled,
    idleLine: AppColors.primaryLight,
    idleLabel: AppColors.textSecondary,
    inlineLogo: true,
    circleSize: 32,
  );

  /// Step 4 (Figma 56:153).
  static const StoreSetupLook preview = StoreSetupLook(
    background: AppColors.background,
    ink: AppColors.primary,
    muted: AppColors.textSecondary,
    titleSize: 28,
    subtitleSize: 14,
    backShowsLabel: true,
    skipUnderlined: false,
    idleStepFill: AppColors.primaryLight,
    idleStepText: AppColors.textDisabled,
    idleLine: AppColors.primaryLight,
    idleLabel: AppColors.textSecondary,
    inlineLogo: true,
    showSkip: false,
    circleSize: 32,
  );
}

/// Back / Skip row, logo, title, subtitle and the 4-step progress bar.
class StoreSetupHeader extends StatelessWidget {
  const StoreSetupHeader({
    super.key,
    required this.look,
    required this.subtitle,
    required this.currentStep,
    required this.onBack,
    this.onSkip,
  });

  static const List<String> stepLabels = [
    'Basic Info',
    'Collections',
    'Portfolio',
    'Store Preview',
  ];

  final StoreSetupLook look;
  final String subtitle;

  /// 0-based index of the active step.
  final int currentStep;
  final VoidCallback onBack;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: onBack,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon(
                        AppIcons.chevronLeft,
                        size: look.backShowsLabel ? 16 : 20,
                        color: look.ink,
                      ),
                      if (look.backShowsLabel) ...[
                        const SizedBox(width: 6),
                        Text(
                          'Back',
                          style: AppText.body(
                            size: 14,
                            weight: FontWeight.w600,
                            color: look.ink,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (look.inlineLogo) AppLogo.inline(),
              if (!look.showSkip)
                const SizedBox(width: 55)
              else
                InkWell(
                  onTap: onSkip,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 12,
                    ),
                    child: Text(
                      'Skip for now',
                      style:
                          AppText.body(
                            size: look.skipUnderlined ? 14 : 13,
                            weight: FontWeight.w600,
                            color: look.muted,
                          ).copyWith(
                            decoration: look.skipUnderlined
                                ? TextDecoration.underline
                                : null,
                          ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (!look.inlineLogo) AppLogo.medium(),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          child: Column(
            children: [
              Text(
                'Set Up Your Store',
                textAlign: TextAlign.center,
                style: AppText.heading(
                  size: look.titleSize,
                  weight: FontWeight.w700,
                  color: look.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: AppText.body(
                  size: look.subtitleSize,
                  color: look.muted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: StoreStepper(look: look, currentStep: currentStep),
        ),
      ],
    );
  }
}

/// Numbered progress bar: finished steps show a tick, the current step is a
/// filled number, later steps are pale.
class StoreStepper extends StatelessWidget {
  const StoreStepper({
    super.key,
    required this.look,
    required this.currentStep,
  });

  final StoreSetupLook look;
  final int currentStep;

  @override
  Widget build(BuildContext context) {
    const labels = StoreSetupHeader.stepLabels;
    return LayoutBuilder(
      builder: (context, constraints) {
        final slot = constraints.maxWidth / labels.length;
        final circle = look.circleSize;
        return Column(
          children: [
            SizedBox(
              height: circle,
              child: Stack(
                children: [
                  for (var i = 0; i < labels.length - 1; i++)
                    Positioned(
                      left: slot * (i + 0.5) + circle / 2 + 4,
                      width: slot - circle - 8,
                      top: circle / 2 - 1,
                      height: 2,
                      child: ColoredBox(
                        color: i < currentStep ? look.ink : look.idleLine,
                      ),
                    ),
                  for (var i = 0; i < labels.length; i++)
                    Positioned(
                      left: slot * (i + 0.5) - circle / 2,
                      top: 0,
                      child: _StepCircle(
                        number: i + 1,
                        state: i < currentStep
                            ? _CircleState.done
                            : i == currentStep
                            ? _CircleState.current
                            : _CircleState.upcoming,
                        look: look,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < labels.length; i++)
                  SizedBox(
                    width: slot,
                    child: Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      style: AppText.body(
                        size: 11,
                        weight: i == currentStep
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: i == currentStep
                            ? look.ink
                            : (look.idleLabel ?? look.idleStepText),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

enum _CircleState { done, current, upcoming }

class _StepCircle extends StatelessWidget {
  const _StepCircle({
    required this.number,
    required this.state,
    required this.look,
  });

  final int number;
  final _CircleState state;
  final StoreSetupLook look;

  @override
  Widget build(BuildContext context) {
    final filled = state != _CircleState.upcoming;
    return Container(
      width: look.circleSize,
      height: look.circleSize,
      decoration: BoxDecoration(
        color: filled ? look.ink : look.idleStepFill,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: state == _CircleState.done
            ? const AppIcon(
                AppIcons.check,
                size: 14,
                color: AppColors.onPrimary,
              )
            : Text(
                '$number',
                style: AppText.body(
                  size: 11,
                  weight: state == _CircleState.current
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: filled ? AppColors.surface : look.idleStepText,
                ),
              ),
      ),
    );
  }
}

/// Footer button used by the store-setup steps (outlined "Previous" or filled
/// primary). Shows a spinner while [loading].
class StoreSetupFooterButton extends StatelessWidget {
  const StoreSetupFooterButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color = AppColors.primary,
    this.outlined = false,
    this.leadingIcon,
    this.trailingIcon,
    this.loading = false,
    this.fontSize = 14,
  });

  final String label;
  final VoidCallback onTap;
  final Color color;
  final bool outlined;
  final String? leadingIcon;
  final String? trailingIcon;
  final bool loading;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final fg = outlined ? color : AppColors.onPrimary;
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: 48,
        decoration: BoxDecoration(
          color: outlined ? AppColors.background : color,
          borderRadius: BorderRadius.circular(12),
          border: outlined ? Border.all(color: color, width: 1.5) : null,
        ),
        child: InkWell(
          onTap: loading ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          child: loading
              ? Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (leadingIcon != null) ...[
                      AppIcon(leadingIcon!, size: 16, color: fg),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: fontSize,
                          weight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: 8),
                      AppIcon(trailingIcon!, size: 16, color: fg),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
