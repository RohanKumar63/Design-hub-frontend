import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';

/// Placeholder for user tabs whose designs have not been built yet.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: AppText.heading(
                size: 28,
                weight: FontWeight.w700,
                color: AppColors.tealDeep,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Coming soon',
              style: AppText.body(size: 14, color: AppColors.taupe),
            ),
          ],
        ),
      ),
    );
  }
}
