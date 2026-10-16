import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/designer_profile.dart';

/// Store tab body: store information, services and portfolio.
class StoreTab extends StatelessWidget {
  const StoreTab({
    super.key,
    required this.profile,
    required this.onViewAll,
    required this.onService,
    required this.onPortfolio,
  });

  final DesignerProfile profile;

  /// Called with the section title ("Our Services", "Portfolio").
  final ValueChanged<String> onViewAll;
  final ValueChanged<DesignerService> onService;
  final ValueChanged<PortfolioItem> onPortfolio;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        const _SectionTitle('Store Information'),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _StoreInfo(profile: p),
        ),
        if (p.services.isNotEmpty) ...[
          const SizedBox(height: 24),
          _SectionTitle(
            'Our Services',
            onViewAll: () => onViewAll('Our Services'),
          ),
          const SizedBox(height: 10),
          _Strip(
            children: [
              for (final s in p.services)
                _ServiceCard(service: s, onTap: () => onService(s)),
            ],
          ),
        ],
        if (p.portfolio.isNotEmpty) ...[
          const SizedBox(height: 22),
          _SectionTitle('Portfolio', onViewAll: () => onViewAll('Portfolio')),
          const SizedBox(height: 10),
          _Strip(
            children: [
              for (final item in p.portfolio)
                _PortfolioTile(item: item, onTap: () => onPortfolio(item)),
            ],
          ),
        ],
      ],
    );
  }
}

/// Section title with an optional "View All →" link (48 px tap height).
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.onViewAll});

  final String title;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final onViewAll = this.onViewAll;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppText.heading(
                size: 22,
                weight: FontWeight.w600,
                color: AppColors.textPrimary,
                height: 28 / 22,
              ),
            ),
          ),
          if (onViewAll != null)
            Semantics(
              button: true,
              label: 'View all $title',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onViewAll,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: SizedBox(
                    height: 48,
                    child: Row(
                      children: [
                        Text(
                          'View All',
                          style: AppText.body(
                            size: 14,
                            weight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        AppIcon(
                          AppIcons.arrowRight,
                          size: 18,
                          color: AppColors.textPrimary,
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

/// Horizontally scrolling row that lines up with the page padding.
class _Strip extends StatelessWidget {
  const _Strip({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            child,
          ],
        ],
      ),
    );
  }
}

/// Hours · address · distance, in one tinted card with dividers.
class _StoreInfo extends StatelessWidget {
  const _StoreInfo({required this.profile});

  final DesignerProfile profile;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    const divider = Padding(
      padding: EdgeInsets.symmetric(horizontal: 7),
      child: VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 11,
              child: _InfoItem(
                icon: AppIcons.clock,
                title: p.isOpenToday ? 'Open Today' : 'Closed Today',
                detail: p.isOpenToday
                    ? Formatters.hoursRange(p.opensAt!, p.closesAt!)
                    : null,
              ),
            ),
            divider,
            Expanded(
              flex: 12,
              child: _InfoItem(
                icon: AppIcons.mapPin,
                title: 'Address',
                detail: p.address,
              ),
            ),
            divider,
            Expanded(
              flex: 10,
              child: _InfoItem(
                icon: AppIcons.car,
                title: Formatters.distance(p.distanceKm),
                detail: Formatters.driveTime(p.driveMinutes),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.title, this.detail});

  final String icon;
  final String title;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(icon, size: 18, color: AppColors.textPrimary),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppText.body(
                  size: 12,
                  weight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 16 / 12,
                ),
              ),
              if (detail != null) ...[
                const SizedBox(height: 3),
                Text(
                  detail!,
                  style: AppText.body(
                    size: 11,
                    color: AppColors.textSecondary,
                    height: 15 / 11,
                  ),
                ),
              ],
            ],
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
          width: 140,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppImage(s.imageUrl, width: 140, height: 96),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Formatters.rupees(s.price),
                      style: AppText.body(
                        size: 15,
                        weight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        AppIcon(
                          AppIcons.clock,
                          size: 12,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            Formatters.days(s.turnaroundDays),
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

class _PortfolioTile extends StatelessWidget {
  const _PortfolioTile({required this.item, required this.onTap});

  final PortfolioItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: item.title,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: AppImage(item.imageUrl, width: 96, height: 108),
        ),
      ),
    );
  }
}
