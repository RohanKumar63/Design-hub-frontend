import '../../../../../core/utils/text_scale.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/mock/mock_media.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/tap_target.dart';
import '../../domain/discovery_models.dart';

// ── Reusable Section Header ──────────────────────────────────────────────────

class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.iconAsset,
    this.iconWidget,
    this.action = 'See all',
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? iconAsset;
  final Widget? iconWidget;
  final String action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (iconWidget != null) ...[
            iconWidget!,
            const SizedBox(width: 8),
          ] else if (iconAsset != null) ...[
            AppIcon(iconAsset!, size: 20, color: AppColors.primary),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.heading(
                    size: 18,
                    weight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      size: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onAction,
            child: MinTapArea(
              minWidth: 0,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    action,
                    style: AppText.body(
                      size: 13,
                      weight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const AppIcon(
                    AppIcons.arrowRight,
                    size: 13,
                    color: AppColors.secondary,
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

// ── Hero Carousel Banner ─────────────────────────────────────────────────────

class HeroCarouselBanner extends StatefulWidget {
  const HeroCarouselBanner({super.key, this.onExplore});

  final VoidCallback? onExplore;

  @override
  State<HeroCarouselBanner> createState() => _HeroCarouselBannerState();
}

class _HeroCarouselBannerState extends State<HeroCarouselBanner> {
  final PageController _controller = PageController();
  int _currentPage = 0;
  Timer? _timer;

  static const _slides = [
    (
      eyebrow: 'BRIDAL COLLECTION ——',
      title: 'Design\nyour Dream Look',
      subtitle:
          'Discover verified designers\nnear you for every special moment.',
      buttonLabel: 'Explore Designers',
      badge: 'Bridal\nSeason',
      imageUrl: MockMedia.bridal01,
      gradientStart: AppColors.primaryDark,
      gradientEnd: AppColors.mediaBackground,
    ),
    (
      eyebrow: 'FESTIVE EDIT ——',
      title: 'Celebrate in\nTimeless Grace',
      subtitle: 'Handcrafted sarees and lehengas\nfor all your celebrations.',
      buttonLabel: 'Explore Designers',
      badge: 'Festive\nSpecial',
      imageUrl: MockMedia.collectionFestive,
      gradientStart: AppColors.primaryDark,
      gradientEnd: AppColors.mediaBackground,
    ),
    (
      eyebrow: 'BESPOKE ATELIER ——',
      title: 'Crafted for\nYour Silhouette',
      subtitle: 'Connect with top couturiers\nand bring your vision to life.',
      buttonLabel: 'Explore Designers',
      badge: 'Couture\nExclusive',
      imageUrl: MockMedia.serviceBridalStudio,
      gradientStart: AppColors.primaryDark,
      gradientEnd: AppColors.mediaBackground,
    ),
    (
      eyebrow: 'HERITAGE WEAVES ——',
      title: 'Royal Craft &\nHeirloom Sarees',
      subtitle: 'Discover authentic silks and\nartisanal weaves for life.',
      buttonLabel: 'Explore Designers',
      badge: 'Heritage\nEdit',
      imageUrl: MockMedia.collectionSaree,
      gradientStart: AppColors.primaryDark,
      gradientEnd: AppColors.mediaBackground,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      final next = (_currentPage + 1) % _slides.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        height: 200 + 90 * (textGrowth(context) - 1),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: PageView.builder(
            controller: _controller,
            itemCount: _slides.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (context, index) {
              final s = _slides[index];
              return Stack(
                fit: StackFit.expand,
                children: [
                  // Dark gradient background
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [s.gradientStart, s.gradientEnd],
                      ),
                    ),
                  ),
                  // Right-side Indian fashion photo
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    width: 175,
                    child: ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [Colors.transparent, AppColors.primaryDark],
                        stops: [0.0, 0.35],
                      ).createShader(bounds),
                      blendMode: BlendMode.dstIn,
                      child: AppImage(
                        s.imageUrl,
                        fit: BoxFit.cover,
                        semanticLabel: s.title,
                      ),
                    ),
                  ),
                  // Left content column
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 120, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          s.eyebrow,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 10,
                            weight: FontWeight.w600,
                            color: AppColors.secondaryLight,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.heading(
                            size: 22,
                            weight: FontWeight.w700,
                            color: AppColors.onPrimary,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 11,
                            color: AppColors.onPrimary.withValues(alpha: 0.85),
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Semantics(
                          button: true,
                          label: s.buttonLabel,
                          child: GestureDetector(
                            onTap: widget.onExplore,
                            behavior: HitTestBehavior.opaque,
                            child: MinTapArea(
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: 40,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.secondaryLight,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        s.buttonLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppText.body(
                                          size: 11,
                                          weight: FontWeight.w700,
                                          color: AppColors.primaryDark,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const AppIcon(
                                      AppIcons.arrowRight,
                                      size: 13,
                                      color: AppColors.primaryDark,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Top-right luxury stamp/badge
                  Positioned(
                    top: 14,
                    right: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border, width: 1),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppIcon(
                            AppIcons.sparkles,
                            size: 12,
                            color: AppColors.secondary,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.badge,
                            textAlign: TextAlign.center,
                            style: AppText.heading(
                              size: 10,
                              weight: FontWeight.w600,
                              color: AppColors.secondary,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Bottom center pagination dots
                  Positioned(
                    bottom: 12,
                    left: 0,
                    right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _slides.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i == _currentPage
                                  ? AppColors.onPrimary
                                  : AppColors.onPrimary.withValues(alpha: 0.3),
                              border: Border.all(
                                color: AppColors.onPrimary.withValues(
                                  alpha: i == _currentPage ? 1.0 : 0.6,
                                ),
                                width: 0.8,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

// ── Explore by Style ─────────────────────────────────────────────────────────

class ExploreByStyleRow extends StatelessWidget {
  const ExploreByStyleRow({
    super.key,
    this.categories,
    this.onSeeAll,
    this.onStyleSelected,
  });

  /// Dynamic categories sent by the discovery API / editable by admin panel.
  final List<StyleCategory>? categories;
  final VoidCallback? onSeeAll;
  final ValueChanged<String>? onStyleSelected;

  static const defaultCategories = [
    StyleCategory(
      id: 'bridal',
      name: 'Bridal',
      imageUrl: MockMedia.styleBridal,
      tag: 'Bridal',
    ),
    StyleCategory(
      id: 'sarees',
      name: 'Sarees',
      imageUrl: MockMedia.styleSarees,
      tag: 'Sarees',
    ),
    StyleCategory(
      id: 'lehengas',
      name: 'Lehengas',
      imageUrl: MockMedia.styleLehengas,
      tag: 'Lehengas',
    ),
    StyleCategory(
      id: 'blouses',
      name: 'Blouses',
      imageUrl: MockMedia.styleBlouses,
      tag: 'Blouses',
    ),
    StyleCategory(
      id: 'indo-western',
      name: 'Indo-Western',
      imageUrl: MockMedia.styleIndoWestern,
      tag: 'Indo-Western',
    ),
    StyleCategory(
      id: 'gowns',
      name: 'Gowns',
      imageUrl: MockMedia.styleGowns,
      tag: 'Gowns',
    ),
    StyleCategory(
      id: 'custom-design',
      name: 'Custom Design',
      imageUrl: MockMedia.styleCustomDesign,
      tag: 'Custom Design',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final list = (categories != null && categories!.isNotEmpty)
        ? categories!
        : defaultCategories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          title: 'Explore by Style',
          action: 'See all',
          onAction: onSeeAll,
        ),
        SizedBox(
          height: 80 + 16 * textGrowth(context),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(width: 4),
            itemBuilder: (context, i) {
              final cat = list[i];
              return Semantics(
                button: true,
                label: 'Explore ${cat.name}',
                child: GestureDetector(
                  onTap: () => onStyleSelected?.call(
                    cat.tag.isNotEmpty ? cat.tag : cat.name,
                  ),
                  child: SizedBox(
                    width: 76,
                    child: Column(
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: const BoxDecoration(
                            color: AppColors.surfaceVariant,
                            shape: BoxShape.circle,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: AppImage(
                            cat.imageUrl,
                            fit: BoxFit.cover,
                            alignment: const Alignment(0, -0.2),
                            semanticLabel: cat.name,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          cat.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppText.body(
                            size: 11,
                            weight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── Designers Near You Card ─────────────────────────────────────────────────

class NearbyDesignerStoreCard extends StatefulWidget {
  const NearbyDesignerStoreCard({
    super.key,
    required this.designer,
    this.onTap,
    this.onFavoriteToggle,
  });

  final DesignerSummary designer;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onFavoriteToggle;

  @override
  State<NearbyDesignerStoreCard> createState() =>
      _NearbyDesignerStoreCardState();
}

class _NearbyDesignerStoreCardState extends State<NearbyDesignerStoreCard> {
  bool _favorite = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.designer;
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        width: 255,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Storefront image with Verified pill & Heart favorite
            SizedBox(
              height: 150,
              width: 255,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppImage(
                    d.imageUrl,
                    fit: BoxFit.cover,
                    semanticLabel: d.name,
                  ),
                  // Top-right Wishlist heart
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Semantics(
                      button: true,
                      label: _favorite
                          ? 'Remove from favourites'
                          : 'Add to favourites',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          setState(() => _favorite = !_favorite);
                          widget.onFavoriteToggle?.call(_favorite);
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Container(
                            width: 32,
                            height: 32,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.scrim,
                              shape: BoxShape.circle,
                            ),
                            child: AppIcon(
                              _favorite ? AppIcons.heartFilled : AppIcons.heart,
                              size: 16,
                              color: _favorite
                                  ? AppColors.like
                                  : AppColors.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Bottom-left Verified badge
                  Positioned(
                    bottom: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.onPrimary.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.successBg,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppIcon(
                            AppIcons.check,
                            size: 11,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Verified',
                            style: AppText.body(
                              size: 10,
                              weight: FontWeight.w700,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Body info
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    d.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      size: 15,
                      weight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Rating & reviews & distance
                  Row(
                    children: [
                      const AppIcon(
                        AppIcons.starFilled,
                        size: 12,
                        color: AppColors.secondaryFill,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        Formatters.rating(d.rating),
                        style: AppText.body(
                          size: 11,
                          weight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          '(${Formatters.reviews(d.reviewCount)})  ·',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const AppIcon(
                        AppIcons.mapPin,
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        Formatters.distanceShort(d.distanceKm),
                        style: AppText.body(
                          size: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Tag pills (single row or wrap)
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final tag in d.tags.take(3))
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            tag,
                            style: AppText.body(
                              size: 10,
                              weight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // View Store CTA
                  Container(
                    width: double.infinity,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'View Store',
                          style: AppText.body(
                            size: 11,
                            weight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const AppIcon(
                          AppIcons.arrowRight,
                          size: 12,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Reel Video Card ─────────────────────────────────────────────────────────

class ReelVideoCard extends StatelessWidget {
  const ReelVideoCard({super.key, required this.reel, this.onTap});

  final ReelPreview reel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Watch reel ${reel.title} by ${reel.designerName}',
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 104,
          height: 156,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppImage(reel.thumbnailUrl, fit: BoxFit.cover),
                const ColoredBox(color: AppColors.scrimLight),
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Row(
                    children: [
                      const AppIcon(
                        AppIcons.play,
                        size: 11,
                        color: AppColors.onPrimary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        Formatters.compactCount(reel.views),
                        style: AppText.body(
                          size: 11,
                          weight: FontWeight.w600,
                          color: AppColors.onPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Editorial Banners ("Wedding Edit" & "Festive Finds") ────────────────────

class EditorialBannersRow extends StatelessWidget {
  const EditorialBannersRow({
    super.key,
    this.onWeddingEditTap,
    this.onFestiveFindsTap,
  });

  final VoidCallback? onWeddingEditTap;
  final VoidCallback? onFestiveFindsTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          // Wedding Edit card
          Expanded(
            child: Semantics(
              button: true,
              label: 'Wedding Edit',
              child: GestureDetector(
                onTap: onWeddingEditTap,
                child: Container(
                  height: 104 + 40 * (textGrowth(context) - 1),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: 0,
                        width: 76,
                        child: ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Colors.transparent, AppColors.primaryDark],
                            stops: [0.0, 0.35],
                          ).createShader(bounds),
                          blendMode: BlendMode.dstIn,
                          child: const AppImage(
                            MockMedia.posterBridalVeil,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Wedding Edit',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.heading(
                                    size: 14,
                                    weight: FontWeight.w700,
                                    color: AppColors.onPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Curated styles for\nyour big day',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body(
                                    size: 10,
                                    color: AppColors.onPrimary.withValues(
                                      alpha: 0.82,
                                    ),
                                    height: 1.25,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: AppColors.secondaryFill,
                                shape: BoxShape.circle,
                              ),
                              child: const AppIcon(
                                AppIcons.arrowRight,
                                size: 12,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Festive Finds card
          Expanded(
            child: Semantics(
              button: true,
              label: 'Festive Finds',
              child: GestureDetector(
                onTap: onFestiveFindsTap,
                child: Container(
                  height: 104 + 40 * (textGrowth(context) - 1),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.surfaceVariant,
                        AppColors.imagePlaceholder,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: 0,
                        width: 76,
                        child: ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Colors.transparent, AppColors.primaryDark],
                            stops: [0.0, 0.35],
                          ).createShader(bounds),
                          blendMode: BlendMode.dstIn,
                          child: const AppImage(
                            MockMedia.collectionFestive,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Festive Finds',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.heading(
                                    size: 14,
                                    weight: FontWeight.w700,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Fresh designs for\nevery celebration',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body(
                                    size: 10,
                                    color: AppColors.textBody,
                                    height: 1.25,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: AppColors.secondaryFill,
                                shape: BoxShape.circle,
                              ),
                              child: const AppIcon(
                                AppIcons.arrowRight,
                                size: 12,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Top Designer Avatar ─────────────────────────────────────────────────────

class TopDesignerAvatar extends StatelessWidget {
  const TopDesignerAvatar({
    super.key,
    required this.designer,
    this.followerCount,
    this.onTap,
  });

  final DesignerSummary designer;
  final int? followerCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final followers = followerCount ?? 8400;
    return Semantics(
      button: true,
      label:
          '${designer.name}, ${Formatters.compactCount(followers)} followers',
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 76,
          child: Column(
            children: [
              // Circular avatar with gold border & verified check
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.secondaryFill,
                        width: 1.5,
                      ),
                    ),
                    padding: const EdgeInsets.all(2),
                    child: ClipOval(
                      child: AppImage(
                        designer.imageUrl,
                        fit: BoxFit.cover,
                        semanticLabel: designer.name,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 18,
                      height: 18,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.onPrimary,
                          width: 1.5,
                        ),
                      ),
                      child: const AppIcon(
                        AppIcons.check,
                        size: 9,
                        color: AppColors.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                designer.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.body(
                  size: 11,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${Formatters.compactCount(followers)} followers',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.body(size: 10, color: AppColors.textHint),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Design Rewards Card ─────────────────────────────────────────────────────

class DesignRewardsCard extends StatelessWidget {
  const DesignRewardsCard({super.key, this.onViewRewards});

  final VoidCallback? onViewRewards;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            // Top Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Gold coin emblem
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLight,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.secondaryFill,
                      width: 1.5,
                    ),
                  ),
                  child: const AppIcon(
                    AppIcons.award,
                    size: 18,
                    color: AppColors.secondaryFill,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Design Rewards',
                        style: AppText.heading(
                          size: 14,
                          weight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Like designer posts and reels to earn points.\nUse points to get special coupons from your favourite designers.',
                        style: AppText.body(
                          size: 10,
                          color: AppColors.textSecondary,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: 'View Rewards',
                  child: GestureDetector(
                    onTap: onViewRewards,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'View Rewards',
                            style: AppText.body(
                              size: 10,
                              weight: FontWeight.w700,
                              color: AppColors.onPrimary,
                            ),
                          ),
                          const SizedBox(width: 3),
                          const AppIcon(
                            AppIcons.arrowRight,
                            size: 10,
                            color: AppColors.onPrimary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(color: AppColors.divider, height: 1),
            const SizedBox(height: 10),
            // Bottom points row
            Row(
              children: [
                _buildStatColumn('Aarohi Couture', '120 points'),
                _buildDivider(),
                _buildStatColumn('Label Nyra', '85 points'),
                _buildDivider(),
                _buildStatColumn('Riwaaz Studio', '60 points'),
                _buildDivider(),
                _buildStatColumn('Meher Designs', '40 points'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() =>
      Container(width: 1, height: 26, color: AppColors.border);

  Widget _buildStatColumn(String store, String points) {
    return Expanded(
      child: Column(
        children: [
          Text(
            store,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppText.body(size: 10, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            points,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppText.body(
              size: 11,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Explore Collections Row ─────────────────────────────────────────────────

class CollectionItem {
  const CollectionItem({required this.title, required this.imageUrl});
  final String title;
  final String imageUrl;
}

class ExploreCollectionsRow extends StatelessWidget {
  const ExploreCollectionsRow({
    super.key,
    this.onSeeAll,
    this.onCollectionSelected,
  });

  final VoidCallback? onSeeAll;
  final ValueChanged<String>? onCollectionSelected;

  static const collections = [
    CollectionItem(
      title: 'Bridal\nLehengas',
      imageUrl: MockMedia.collectionBridal,
    ),
    CollectionItem(
      title: 'Designer\nSarees',
      imageUrl: MockMedia.collectionSarees,
    ),
    CollectionItem(
      title: 'Custom\nDesigns',
      imageUrl: MockMedia.collectionCustomDesigns,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          title: 'Explore Collections',
          iconAsset: AppIcons.layoutGrid,
          action: 'See all',
          onAction: onSeeAll,
        ),
        SizedBox(
          height: 104 + 40 * (textGrowth(context) - 1),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: collections.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final c = collections[i];
              return Semantics(
                button: true,
                label: c.title.replaceAll('\n', ' '),
                child: GestureDetector(
                  onTap: () =>
                      onCollectionSelected?.call(c.title.replaceAll('\n', ' ')),
                  child: Container(
                    width: 155,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  c.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.heading(
                                    size: 13,
                                    weight: FontWeight.w700,
                                    color: AppColors.primary,
                                    height: 1.2,
                                  ),
                                ),
                                Container(
                                  width: 22,
                                  height: 22,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const AppIcon(
                                    AppIcons.arrowRight,
                                    size: 11,
                                    color: AppColors.onPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 68,
                          height: 104 + 40 * (textGrowth(context) - 1),
                          child: AppImage(c.imageUrl, fit: BoxFit.cover),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── Become a Designer Banner ────────────────────────────────────────────────

class BecomeDesignerBanner extends StatelessWidget {
  const BecomeDesignerBanner({super.key, this.onJoin});

  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 90,
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Colors.transparent, AppColors.primaryDark],
                  stops: [0.0, 0.4],
                ).createShader(bounds),
                blendMode: BlendMode.dstIn,
                child: const AppImage(
                  MockMedia.serviceBlouseForm,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Become a Designer on DesignHub',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.heading(
                            size: 14,
                            weight: FontWeight.w700,
                            color: AppColors.onPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Showcase your work, get discovered, and grow your business.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 10,
                            color: AppColors.onPrimary.withValues(alpha: 0.82),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Semantics(
                          button: true,
                          label: 'Join as a Designer',
                          child: GestureDetector(
                            onTap: onJoin,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryLight,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Join as a Designer',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.body(
                                        size: 11,
                                        weight: FontWeight.w700,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const AppIcon(
                                    AppIcons.arrowRight,
                                    size: 12,
                                    color: AppColors.primaryDark,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: MediaQuery.sizeOf(context).width * 0.18),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Stores List Card ────────────────────────────────────────────────────────

/// Row card in the home "Stores" list: store photo (heart + logo) on the
/// left; name, rating, category, place and pitch on the right.
class StoreListCard extends StatefulWidget {
  const StoreListCard({
    super.key,
    required this.store,
    this.onTap,
    this.onFavoriteToggle,
  });

  final DesignerSummary store;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onFavoriteToggle;

  @override
  State<StoreListCard> createState() => _StoreListCardState();
}

class _StoreListCardState extends State<StoreListCard> {
  bool _favorite = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final rating =
        '${s.rating.toStringAsFixed(1)} (${Formatters.compactCount(s.reviewCount)})';
    return Semantics(
      button: true,
      label: '${s.name}, rated $rating',
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Store photo with heart and logo
                SizedBox(
                  width: MediaQuery.sizeOf(context).width * 0.4,
                  child: Stack(
                    children: [
                      const SizedBox(height: 132),
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: AppImage(
                              s.imageUrl,
                              fit: BoxFit.cover,
                              semanticLabel: s.name,
                            ),
                          ),
                        ),
                      ),
                      if (s.logoUrl != null)
                        Positioned(
                          left: 12,
                          bottom: 12,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.imagePlaceholder,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppColors.surface,
                                width: 2,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: AppImage(s.logoUrl, fit: BoxFit.cover),
                          ),
                        ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Semantics(
                          button: true,
                          label: _favorite
                              ? 'Remove from favourites'
                              : 'Add to favourites',
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              setState(() => _favorite = !_favorite);
                              widget.onFavoriteToggle?.call(_favorite);
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Container(
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: AppColors.surface,
                                  shape: BoxShape.circle,
                                ),
                                child: AppIcon(
                                  _favorite
                                      ? AppIcons.heartFilled
                                      : AppIcons.heart,
                                  size: 15,
                                  color: _favorite
                                      ? AppColors.like
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Details
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 12, 10, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                s.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body(
                                  size: 14,
                                  weight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.success,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const AppIcon(
                                    AppIcons.starFilled,
                                    size: 10,
                                    color: AppColors.onPrimary,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    rating,
                                    style: AppText.body(
                                      size: 10,
                                      weight: FontWeight.w700,
                                      color: AppColors.onPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (s.category.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            s.category.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(
                              size: 10,
                              weight: FontWeight.w700,
                              color: AppColors.secondary,
                            ).copyWith(letterSpacing: 0.4),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const AppIcon(
                              AppIcons.mapPin,
                              size: 12,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                s.city,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body(
                                  size: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                s.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body(
                                  size: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const AppIcon(
                              AppIcons.chevronRight,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Legacy / Backwards-Compatible Components ────────────────────────────────

/// "Reels for You" thumbnail (100 x 150) with view count and caption.
class ReelPreviewCard extends StatelessWidget {
  const ReelPreviewCard({super.key, required this.reel, this.onTap});

  final ReelPreview reel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ReelVideoCard(reel: reel, onTap: onTap);
  }
}

/// Tall "Top Designers" card (190 wide).
class TopDesignerCard extends StatelessWidget {
  const TopDesignerCard({super.key, required this.designer, this.onTap});

  final DesignerSummary designer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TopDesignerAvatar(designer: designer, onTap: onTap);
  }
}

/// Horizontal "Nearby Designers" row card with a favourite toggle.
class NearbyDesignerCard extends StatelessWidget {
  const NearbyDesignerCard({super.key, required this.designer, this.onTap});

  final DesignerSummary designer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return NearbyDesignerStoreCard(designer: designer, onTap: onTap);
  }
}

/// Always-visible label for promoted items (PRD §10).
class SponsoredBadge extends StatelessWidget {
  const SponsoredBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'Sponsored',
        style: AppText.body(
          size: 10,
          weight: FontWeight.w700,
          color: AppColors.onSecondary,
        ),
      ),
    );
  }
}
