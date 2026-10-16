import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/designer_profile.dart';

/// Store tab body (Figma 179:1417): collections, store info, promo,
/// services and portfolio.
class StoreTab extends StatelessWidget {
  const StoreTab({
    super.key,
    required this.profile,
    required this.onViewAll,
    required this.onService,
    required this.onPortfolio,
  });

  final DesignerProfile profile;

  /// Called with the section title ("Featured Collections", …).
  final ValueChanged<String> onViewAll;
  final ValueChanged<DesignerService> onService;
  final ValueChanged<PortfolioItem> onPortfolio;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final h18 = AppText.heading(
      size: 18,
      weight: FontWeight.w600,
      color: AppColors.primary,
      height: 24 / 18,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (p.featuredCollections.isNotEmpty) ...[
            const SizedBox(height: 18),
            _LinkHeader(
              title: 'Featured Collections',
              style: h18,
              onTap: () => onViewAll('Featured Collections'),
            ),
            _ImageStrip(items: p.featuredCollections, onTap: onPortfolio),
          ],
          const SizedBox(height: 22),
          Text('Store Information', style: h18),
          const SizedBox(height: 10),
          _StoreInfo(profile: p),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AppImage(
              p.promoUrl,
              height: 166,
              width: double.infinity,
              // Fill (as in Figma) so the artwork's text is never cropped.
              fit: BoxFit.fill,
              semanticLabel: '${p.name} promotion',
            ),
          ),
          if (p.services.isNotEmpty) ...[
            const SizedBox(height: 12),
            _ServicesHeader(onViewAll: () => onViewAll('Our Services')),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, s) in p.services.indexed) ...[
                    if (i > 0) const SizedBox(width: 10),
                    _ServiceCard(service: s, onTap: () => onService(s)),
                  ],
                ],
              ),
            ),
          ],
          if (p.portfolio.isNotEmpty) ...[
            const SizedBox(height: 16),
            _LinkHeader(
              title: 'Portfolio',
              style: AppText.heading(
                size: 20,
                weight: FontWeight.w600,
                color: AppColors.primary,
                height: 26 / 20,
              ),
              onTap: () => onViewAll('Portfolio'),
            ),
            _ImageStrip(items: p.portfolio, onTap: onPortfolio),
          ],
        ],
      ),
    );
  }
}

/// Section title with a "View All ›" link (44 px tap height).
class _LinkHeader extends StatelessWidget {
  const _LinkHeader({
    required this.title,
    required this.style,
    required this.onTap,
  });

  final String title;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: style)),
        Semantics(
          button: true,
          label: 'View all $title',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              height: 44,
              child: Row(
                children: [
                  Text(
                    'View All',
                    style: AppText.body(
                      size: 12,
                      weight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  AppIcon(
                    AppIcons.chevronRight,
                    size: 14,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Up to four equal image tiles in a row (portfolio / collections).
class _ImageStrip extends StatelessWidget {
  const _ImageStrip({required this.items, required this.onTap});

  final List<PortfolioItem> items;
  final ValueChanged<PortfolioItem> onTap;

  @override
  Widget build(BuildContext context) {
    final shown = items.take(4).toList();
    return Row(
      children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: i < shown.length
                ? Semantics(
                    button: true,
                    label: shown[i].title,
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: () => onTap(shown[i]),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: AppImage(shown[i].imageUrl, height: 104),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
  }
}

class _StoreInfo extends StatelessWidget {
  const _StoreInfo({required this.profile});

  final DesignerProfile profile;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final strong = AppText.body(
      size: 11,
      weight: FontWeight.w500,
      color: AppColors.textPrimary,
      height: 16 / 11,
    );
    final muted = AppText.body(
      size: 11,
      color: AppColors.textSecondary,
      height: 16 / 11,
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AppIcon(AppIcons.clock, size: 24, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.isOpenToday ? 'Open Today' : 'Closed Today',
                            style: AppText.body(
                              size: 12,
                              color: AppColors.textPrimary,
                              height: 16 / 12,
                            ),
                          ),
                          if (p.isOpenToday) ...[
                            const SizedBox(height: 2),
                            Text(
                              Formatters.hoursRange(p.opensAt!, p.closesAt!),
                              style: AppText.body(
                                size: 12,
                                color: AppColors.textSecondary,
                                height: 16 / 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppIcon(AppIcons.car, size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Formatters.distance(p.distanceKm),
                            style: strong,
                          ),
                          Text(
                            Formatters.driveTime(p.driveMinutes),
                            style: muted,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(
              width: 1,
              height: 32,
              child: ColoredBox(color: AppColors.border),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIcon(AppIcons.mapPin, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Address', style: strong),
                        Text(p.address, style: muted),
                      ],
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

class _ServicesHeader extends StatelessWidget {
  const _ServicesHeader({required this.onViewAll});

  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Our Services',
            style: AppText.heading(
              size: 16,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        Semantics(
          button: true,
          label: 'View all services',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: onViewAll,
            child: Text(
              'View All',
              style: AppText.body(
                size: 12,
                weight: FontWeight.w600,
                color: AppColors.secondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service, required this.onTap});

  final DesignerService service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = service;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 120,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppImage(s.imageUrl, width: 120, height: 100),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 11,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Formatters.rupees(s.price),
                      style: AppText.body(
                        size: 12,
                        weight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        AppIcon(
                          AppIcons.clock,
                          size: 10,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          Formatters.days(s.turnaroundDays),
                          style: AppText.body(
                            size: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
