import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import 'app_icon.dart';

/// Full-width rounded button with a label and optional leading/trailing icon.
/// Solid by default; pass [gradient] for the gold style.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.iconAsset,
    this.leadingIconAsset,
    this.height = 48,
    this.radius = 24,
    this.background = AppColors.primary,
    this.gradient,
    this.border,
    this.labelStyle,
    this.gap = 8,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? iconAsset;
  final String? leadingIconAsset;
  final double height;
  final double radius;
  final Color background;
  final Gradient? gradient;
  final BoxBorder? border;
  final TextStyle? labelStyle;
  final double gap;

  /// Shows a spinner and ignores taps while true.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final style =
        labelStyle ??
        AppText.body(
          size: 14,
          weight: FontWeight.w600,
          color: AppColors.onPrimary,
        );
    final shape = BorderRadius.circular(radius);
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: height,
        decoration: BoxDecoration(
          color: gradient == null ? background : null,
          gradient: gradient,
          borderRadius: shape,
          border: border,
        ),
        child: InkWell(
          onTap: loading ? null : onPressed,
          borderRadius: shape,
          child: loading
              ? Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: style.color ?? AppColors.surface,
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (leadingIconAsset != null) ...[
                      AppIcon(
                        leadingIconAsset!,
                        size: 16,
                        color: style.color ?? AppColors.surface,
                      ),
                      SizedBox(width: gap),
                    ],
                    // A label too wide for the button shrinks to fit
                    // instead of overflowing (small phones, large text).
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(label, style: style, maxLines: 1),
                      ),
                    ),
                    if (iconAsset != null) ...[
                      SizedBox(width: gap),
                      AppIcon(
                        iconAsset!,
                        size: 16,
                        color: style.color ?? AppColors.surface,
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
