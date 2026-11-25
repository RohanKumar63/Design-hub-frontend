import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Shared surface styles for widgets that draw their own box (a
/// `Container` / `Ink` decoration) instead of a Material [Card], so both
/// look the same: white, rounded, raised by a soft shadow, no outline.
abstract final class AppDecor {
  /// Corner radius of cards and grouped sections.
  static const double radius = 16;

  /// A wide, faint shadow plus a tight contact shadow.
  static const List<BoxShadow> cardShadows = [
    BoxShadow(
      color: AppColors.cardShadow,
      blurRadius: 18,
      offset: Offset(0, 6),
      spreadRadius: -4,
    ),
    BoxShadow(
      color: AppColors.cardShadowTight,
      blurRadius: 3,
      offset: Offset(0, 1),
    ),
  ];

  /// A white raised card.
  static BoxDecoration card({double radius = AppDecor.radius}) => BoxDecoration(
    color: AppColors.card,
    borderRadius: BorderRadius.circular(radius),
    boxShadow: cardShadows,
  );

  /// A flat warm-tinted panel (info boxes, inner groups inside a card).
  static BoxDecoration tonal({double radius = 12}) => BoxDecoration(
    color: AppColors.surfaceVariant,
    borderRadius: BorderRadius.circular(radius),
  );
}

/// Button styles the theme cannot give per variant (the theme's
/// [FilledButton] style also applies to `FilledButton.tonal`).
abstract final class AppButtonStyles {
  /// Pale green with green text: secondary actions next to a filled one
  /// ("View", "Share", "See details").
  static ButtonStyle get tonal => FilledButton.styleFrom(
    backgroundColor: AppColors.primaryLight,
    foregroundColor: AppColors.primary,
    disabledBackgroundColor: AppColors.surfaceVariant,
    disabledForegroundColor: AppColors.textDisabled,
  );

  /// Red outline for destructive actions (Delete, Deactivate).
  static ButtonStyle get danger => OutlinedButton.styleFrom(
    foregroundColor: AppColors.error,
    side: const BorderSide(color: AppColors.error),
  );
}
