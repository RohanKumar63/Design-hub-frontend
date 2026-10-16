import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_logo.dart';
import '../../../../../core/widgets/fit_scroll.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/content/app_banners.dart';

/// DESIGNER section: "Your Store is Live!" after publishing (Figma 256:1482).
class StoreLiveScreen extends StatelessWidget {
  const StoreLiveScreen({super.key});

  void _comingSoon(BuildContext context, String what) {
    // TODO(confirm): wire to the real designer screen once it is designed.
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$what is coming soon')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FitScroll(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: InkWell(
                  onTap: () => context.go(AppRoutes.designerHome),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppIcon(
                          AppIcons.chevronLeft,
                          size: 16,
                          color: AppColors.textPrimary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Back',
                          style: AppText.body(
                            size: 15,
                            weight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: _BrandRow(),
              ),
              const SizedBox(height: 16),
              const _Hero(),
              const SizedBox(height: 22),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    AppButton(
                      label: 'View My Store',
                      iconAsset: AppIcons.arrowRight,
                      height: 40,
                      radius: 27,
                      gap: 10,
                      background: AppColors.primary,
                      labelStyle: AppText.body(
                        size: 14.5,
                        weight: FontWeight.w700,
                        color: AppColors.background,
                      ),
                      onPressed: () => _comingSoon(context, 'Your store page'),
                    ),
                    const SizedBox(height: 7),
                    AppButton(
                      label: 'Go to Designer Dashboard',
                      height: 40,
                      radius: 27,
                      background: AppColors.background,
                      border: Border.all(color: AppColors.primary),
                      labelStyle: AppText.body(
                        size: 14.5,
                        weight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                      onPressed: () => context.go(AppRoutes.designerHome),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: _WhatsNextHeader(),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _NextCard(
                          icon: AppIcons.calendar,
                          title: 'Manage Bookings',
                          body: 'Track and respond to client requests effortlessly.',
                          onTap: () => _comingSoon(context, 'Bookings'),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _NextCard(
                          icon: AppIcons.trendingUp,
                          title: 'Grow Your Brand',
                          body: 'Reach more clients and build your reputation.',
                          onTap: () => _comingSoon(context, 'Growth tools'),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _NextCard(
                          icon: AppIcons.pencil,
                          title: 'Keep Creating',
                          body: 'Add new designs, services and offers anytime.',
                          onTap: () => _comingSoon(context, 'Store editing'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: _ProTip(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Script-style accent (Figma uses Dancing Script; the app keeps to Playfair
/// + Montserrat, so it is Playfair italic).
TextStyle _script(double size) => AppText.heading(
  size: size,
  weight: FontWeight.w700,
  color: AppColors.textSecondary,
  height: 1.05,
).copyWith(fontStyle: FontStyle.italic);

class _BrandRow extends StatelessWidget {
  const _BrandRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: AppLogo.inline(),
          ),
        ),
        Transform.rotate(
          angle: -21.93 * math.pi / 180,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Design Your',
                style: _script(16),
                textAlign: TextAlign.right,
              ),
              Text('Tomorrow', style: _script(16), textAlign: TextAlign.right),
              const SizedBox(height: 4),
              Container(width: 40, height: 2, color: AppColors.secondaryFill),
            ],
          ),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 235,
      child: Stack(
        children: [
          Positioned(
            left: 20,
            top: 0,
            right: 190,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SUCCESS',
                  style: AppText.body(
                    size: 11,
                    color: AppColors.textSecondary,
                    letterSpacing: 1.54,
                  ),
                ),
                const SizedBox(height: 12),
                Text.rich(
                  TextSpan(
                    style: AppText.heading(
                      size: 34,
                      weight: FontWeight.w700,
                      color: AppColors.primary,
                      height: 40 / 34,
                    ),
                    children: const [
                      TextSpan(text: 'Your Store\nis '),
                      TextSpan(
                        text: 'Live!',
                        style: TextStyle(color: AppColors.secondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Your creative space is now ready to be discovered. '
                  'Clients can explore your work, services and book directly.',
                  style: AppText.body(
                    size: 12,
                    color: AppColors.textSecondary,
                    height: 17 / 12,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: -5,
            top: 0,
            width: 187,
            height: 235,
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(130),
                bottomLeft: Radius.circular(20),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const BannerImage(
                    BannerSlot.storeLiveHero,
                    alignment: Alignment(0, 0.2),
                  ),
                  const Positioned(left: 46, bottom: 6, child: _LiveBadge()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 21,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: AppColors.success,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            'STORE LIVE',
            style: AppText.body(
              size: 10,
              weight: FontWeight.w700,
              color: AppColors.background,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _WhatsNextHeader extends StatelessWidget {
  const _WhatsNextHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          "What's Next?",
          style: AppText.heading(
            size: 20,
            weight: FontWeight.w600,
            color: AppColors.primary,
            height: 26 / 20,
          ),
        ),
        const SizedBox(width: 12),
        const SizedBox(
          width: 40,
          child: Divider(height: 1, thickness: 1, color: AppColors.divider),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'MAKE THE MOST OF DESIGNHUB',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body(
              size: 10,
              weight: FontWeight.w500,
              color: AppColors.textHint,
              letterSpacing: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _NextCard extends StatelessWidget {
  const _NextCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 8, 13, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Circle(
                size: 36,
                child: AppIcon(icon, size: 18, color: AppColors.primary),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: AppText.body(
                  size: 12.5,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: AppText.body(
                  size: 10,
                  color: AppColors.textSecondary,
                  height: 14 / 10,
                ),
              ),
              const Spacer(),
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerRight,
                child: _Circle(
                  size: 30,
                  child: AppIcon(
                    AppIcons.arrowRight,
                    size: 14,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.size, required this.child});

  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(
      color: AppColors.primaryLight,
      shape: BoxShape.circle,
    ),
    child: Center(child: child),
  );
}

class _ProTip extends StatelessWidget {
  const _ProTip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: AppIcon(
                AppIcons.lightbulb,
                size: 18,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PRO TIP',
                  style: AppText.body(
                    size: 10,
                    weight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Keep your portfolio and services updated to attract more clients.',
                  style: AppText.body(
                    size: 12,
                    color: AppColors.primary,
                    height: 17 / 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('Good Design', style: _script(13)),
              Text('Finds People', style: _script(13)),
            ],
          ),
        ],
      ),
    );
  }
}
