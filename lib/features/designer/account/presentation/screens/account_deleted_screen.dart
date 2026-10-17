import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_logo.dart';
import '../widgets/settings_widgets.dart';

/// DESIGNER: shown once the account is deleted (Figma 124:1250).
/// Lives outside the designer shell: the account no longer exists, so the
/// designer bottom nav is not shown and the only way on is "Back to Welcome".
class AccountDeletedScreen extends StatelessWidget {
  const AccountDeletedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Going back would land on pages of an account that no longer exists.
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            children: [
              Center(child: AppLogo.inline()),
              const SizedBox(height: 24),
              const Center(child: _Illustration()),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: [
                    Text(
                      'Account Deleted',
                      textAlign: TextAlign.center,
                      style: AppText.heading(
                        size: 34,
                        weight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Your account has been successfully deleted.',
                      textAlign: TextAlign.center,
                      style: AppText.body(
                        size: 15,
                        weight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Thank you for being a part of DesignHub. We're grateful "
                      'to have had you in our community. Wishing you all the '
                      'best for your future journey! 💚',
                      textAlign: TextAlign.center,
                      style: AppText.body(
                        size: 13,
                        weight: FontWeight.w500,
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const _Card(
                icon: AppIcons.mail,
                iconColor: AppColors.primary,
                background: AppColors.primaryLight,
                iconBackground: AppColors.surface,
                title: 'Confirmation Email Sent',
                body:
                    "We've sent a confirmation email to your registered email "
                    'address for your records.',
              ),
              const SizedBox(height: 20),
              const _Card(
                icon: AppIcons.heart,
                iconColor: AppColors.error,
                background: AppColors.errorBg,
                iconBackground: AppColors.surface,
                title: 'Goodbye!',
                body:
                    "You'll always be a part of the DesignHub family. Keep "
                    'creating, keep designing! ✨',
              ),
              const SizedBox(height: 24),
              // Figma uses Parisienne; the app keeps to its two fonts.
              Text(
                'Design a Brighter Tomorrow',
                textAlign: TextAlign.center,
                style: AppText.heading(
                  size: 24,
                  color: AppColors.textSecondary,
                ).copyWith(fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 24),
              SettingsButton(
                label: 'Back to Welcome',
                color: AppColors.primary,
                onPressed: () => context.go(AppRoutes.welcome),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pale circle with a person and a check badge, between two soft clouds.
class _Illustration extends StatelessWidget {
  const _Illustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      height: 180,
      child: Stack(
        children: [
          Positioned(
            left: 10,
            top: 50,
            child: _Cloud(width: 80, height: 80, alpha: 0.4),
          ),
          Positioned(
            left: 170,
            top: 60,
            child: _Cloud(width: 100, height: 70, alpha: 0.5),
          ),
          Positioned(
            left: 68,
            top: 10,
            child: Container(
              width: 144,
              height: 144,
              decoration: const BoxDecoration(
                color: AppColors.successBg,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: AppIcon(
                  AppIcons.user,
                  size: 64,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          Positioned(
            left: 172,
            top: 106,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.success,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.background, width: 3),
              ),
              child: const Center(
                child: AppIcon(
                  AppIcons.check,
                  size: 18,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Cloud extends StatelessWidget {
  const _Cloud({
    required this.width,
    required this.height,
    required this.alpha,
  });

  final double width;
  final double height;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.primaryLight.withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(height),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.icon,
    required this.iconColor,
    required this.background,
    required this.iconBackground,
    required this.title,
    required this.body,
  });

  final String icon;
  final Color iconColor;
  final Color background;
  final Color iconBackground;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          IconDot(
            icon: icon,
            size: 48,
            iconSize: 22,
            background: iconBackground,
            color: iconColor,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.heading(
                    size: 16,
                    weight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: AppText.body(
                    size: 12,
                    weight: FontWeight.w500,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
