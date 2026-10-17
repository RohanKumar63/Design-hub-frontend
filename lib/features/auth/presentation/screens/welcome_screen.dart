import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_logo.dart';
import '../widgets/auth_decorations.dart';

/// Welcome / splash screen (Figma 82:243).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    final labelStyle = AppText.body(
      size: 16,
      weight: FontWeight.w500,
      color: AppColors.background,
    );

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(AppImages.welcomeBackground, fit: BoxFit.cover),
          SvgPicture.asset(
            'assets/icons/welcome_overlay.svg',
            fit: BoxFit.fill,
          ),
          LeafDecoration(
            asset: 'assets/icons/leaf_welcome.svg',
            cx: 385,
            cy: height * 0.534,
            width: 138.5,
            height: 114.3,
            angleDeg: 27.6,
          ),
          // "Fashion Lives Here" editorial label.
          Positioned(
            right: 22,
            top: height * 0.238,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Fashion', style: labelStyle),
                const SizedBox(height: 7),
                Text('Lives', style: labelStyle),
                const SizedBox(height: 7),
                Text('Here', style: labelStyle),
                const SizedBox(height: 8),
                SvgPicture.asset(
                  'assets/icons/line_gold.svg',
                  width: 46,
                  height: 2,
                ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
              child: Column(
                children: [
                  const Spacer(),
                  AppLogo.large(),
                  const SizedBox(height: 46),
                  Text(
                    'Style Your Story\nwith the Best Designers',
                    textAlign: TextAlign.center,
                    style: AppText.body(
                      size: 18,
                      weight: FontWeight.w500,
                      color: AppColors.onPrimary,
                    ),
                  ),
                  const SizedBox(height: 32),
                  AppButton(
                    label: 'Get Started',
                    iconAsset: AppIcons.arrowRight,
                    height: 56,
                    radius: 16,
                    gap: 14,
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.secondaryLight,
                        AppColors.secondaryFill,
                      ],
                    ),
                    labelStyle: AppText.body(
                      size: 16,
                      weight: FontWeight.w600,
                      color: AppColors.primaryDark,
                    ),
                    onPressed: () => context.go(AppRoutes.role),
                  ),
                  SizedBox(height: height * 0.12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
