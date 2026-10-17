import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';

/// Small "Soon" tag for a control whose feature is not built yet, so it
/// reads as planned rather than broken before anyone taps it.
class SoonBadge extends StatelessWidget {
  const SoonBadge({super.key, this.onDark = false});

  /// On a dark button: light tag.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: onDark
            ? AppColors.onPrimary.withValues(alpha: 0.2)
            : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'Soon',
        style: AppText.body(
          size: 10,
          weight: FontWeight.w700,
          color: onDark ? AppColors.surface : AppColors.secondary,
          height: 1.2,
        ),
      ),
    );
  }
}

/// The one message for a tapped "Soon" control.
void showComingSoon(BuildContext context, String what) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$what is coming soon')));
}
