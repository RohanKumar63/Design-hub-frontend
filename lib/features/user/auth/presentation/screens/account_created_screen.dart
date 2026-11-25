import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/fit_scroll.dart';
import '../../../../../core/widgets/app_logo.dart';
import '../../../../auth/presentation/widgets/auth_decorations.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/content/app_banners.dart';

/// Account created confirmation (Figma 537:299).
class AccountCreatedScreen extends StatelessWidget {
  const AccountCreatedScreen({super.key, this.name = 'there'});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.authBackground,
      body: Stack(
        children: [
          const AuthWaveFooter(height: 204, bottom: -26),
          SafeArea(
            child: FitScroll(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SizedBox(
                    height: 108,
                    child: Stack(
                      children: [
                        Center(child: AppLogo.compact()),
                        Positioned(
                          right: 36,
                          top: 59,
                          child: _EditorialLabel(),
                        ),
                      ],
                    ),
                  ),
                  const _SuccessTick(),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      children: [
                        Text(
                          'Account Created Successfully!',
                          textAlign: TextAlign.center,
                          style: AppText.heading(
                            size: 30,
                            weight: FontWeight.w600,
                            color: AppColors.primary,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text.rich(
                          TextSpan(
                            text: 'Welcome to Flaunze, ',
                            style: AppText.body(
                              size: 15,
                              color: AppColors.textPrimary,
                            ),
                            children: [
                              TextSpan(
                                text: '$name!',
                                style: AppText.body(
                                  size: 15,
                                  weight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'You’re now ready to explore amazing designers and bring your style to life.',
                          textAlign: TextAlign.center,
                          style: AppText.body(
                            size: 12,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(100),
                        child: SizedBox(
                          height: 269,
                          width: double.infinity,
                          child: const BannerImage(BannerSlot.accountCreated),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(top: 164),
                        child: _ActionCard(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const LeafDecoration(
            asset: 'assets/icons/leaf_success_1.svg',
            cx: 13,
            cy: 152,
            width: 114,
            height: 109.5,
            angleDeg: 117.99,
            anchorRight: false,
          ),
          const LeafDecoration(
            asset: 'assets/icons/leaf_success_2.svg',
            cx: 10,
            cy: 126,
            width: 157.2,
            height: 122.7,
            angleDeg: 116.52,
            anchorRight: false,
          ),
        ],
      ),
    );
  }
}

class _EditorialLabel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = AppText.body(size: 10, color: AppColors.secondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text('FASHION', style: style),
        const SizedBox(height: 2),
        Text('CONNECTS', style: style),
        const SizedBox(height: 2),
        Text('PEOPLE', style: style),
        const SizedBox(height: 2),
        SvgPicture.asset(
          'assets/icons/line_gold_short.svg',
          width: 28,
          height: 2,
        ),
      ],
    );
  }
}

class _SuccessTick extends StatelessWidget {
  const _SuccessTick();

  @override
  Widget build(BuildContext context) {
    Widget sparkle(String n, double l, double t, double w, double h) =>
        Positioned(
          left: l,
          top: t,
          child: SvgPicture.asset(
            'assets/icons/sparkle_$n.svg',
            width: w,
            height: h,
          ),
        );
    return SizedBox(
      width: 76,
      height: 76,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: const BoxDecoration(
              color: AppColors.successBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: AppIcon(AppIcons.check, size: 28, color: AppColors.primary),
          ),
          sparkle('1', -20, -10, 12, 12),
          sparkle('2', 90, 10, 10, 12),
          sparkle('3', 80, 60, 8, 8),
          sparkle('4', -15, 50, 9, 9),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          AppButton(
            label: 'Explore Designers',
            iconAsset: AppIcons.arrowRight,
            gap: 8,
            onPressed: () => context.go(AppRoutes.home),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: const [
                  Expanded(
                    child: _Feature(
                      icon: AppIcons.search,
                      title: 'Discover',
                      subtitle: 'Explore talented designers',
                    ),
                  ),
                  _VerticalDivider(),
                  Expanded(
                    child: _Feature(
                      icon: AppIcons.calendar,
                      title: 'Book',
                      subtitle: 'Schedule appointments',
                    ),
                  ),
                  _VerticalDivider(),
                  Expanded(
                    child: _Feature(
                      icon: AppIcons.heart,
                      title: 'Get Inspired',
                      subtitle: 'Create your unique style',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider();

  @override
  Widget build(BuildContext context) =>
      const VerticalDivider(width: 1, thickness: 1, color: AppColors.divider);
}

class _Feature extends StatelessWidget {
  const _Feature({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final String icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.authBackground,
              shape: BoxShape.circle,
            ),
            child: AppIcon(icon, size: 16, color: AppColors.primaryDark),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: AppText.body(
              size: 12,
              weight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppText.body(
              size: 10,
              weight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
