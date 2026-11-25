import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/widgets/app_icon.dart';

/// The gold coin used across the wallet and the "+1 Coin" popup.
class CoinBadge extends StatelessWidget {
  const CoinBadge({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            colors: [AppColors.secondaryLight, AppColors.secondaryFill],
            center: Alignment(-0.3, -0.4),
            radius: 0.9,
          ),
          border: Border.all(
            color: AppColors.secondary,
            width: math.max(1, size * 0.05),
          ),
          boxShadow: size >= 40
              ? const [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
        ),
        padding: EdgeInsets.all(size * 0.14),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.secondary.withValues(alpha: 0.5),
              width: math.max(1, size * 0.03),
            ),
          ),
          alignment: Alignment.center,
          child: AppIcon(
            AppIcons.sparkles,
            size: size * 0.38,
            color: AppColors.secondary,
          ),
        ),
      ),
    );
  }
}

/// Coin count with the coin in front: "🪙 120".
class CoinAmount extends StatelessWidget {
  const CoinAmount({
    super.key,
    required this.coins,
    this.size = 14,
    this.style,
  });

  final int coins;
  final double size;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CoinBadge(size: size + 4),
        const SizedBox(width: 6),
        Text('$coins', style: style),
      ],
    );
  }
}

/// Badge colours by discount size, shared by the customer's wallet and the
/// designer's Store Coupons page.
(Color bg, Color fg) couponTierColors(int percent) => switch (percent) {
  <= 10 => (AppColors.errorBg, AppColors.error),
  <= 15 => (AppColors.warningBg, AppColors.warningText),
  _ => (AppColors.successBg, AppColors.success),
};
