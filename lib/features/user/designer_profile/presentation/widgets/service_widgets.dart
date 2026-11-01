import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/designer_profile.dart';

/// Icon for a backend service `iconKey`; unknown keys get a neutral icon,
/// so a new kind added by the admin never breaks the page.
String serviceIcon(String? key) => switch (key) {
  'bridal' || 'festive' => AppIcons.categoryDress,
  'saree' => AppIcons.scissors,
  'blouse' => AppIcons.shirt,
  'menswear' => AppIcons.categoryHanger,
  'fabric' => AppIcons.layers,
  'gown' => AppIcons.categoryCrown,
  _ => AppIcons.sparkles,
};

/// Round mint badge with the service icon (34 in the list, 48 in the popup).
class ServiceIconBadge extends StatelessWidget {
  const ServiceIconBadge({
    super.key,
    required this.iconKey,
    this.size = 34,
    this.iconSize = 20,
    this.color = AppColors.primaryLight,
  });

  final String? iconKey;
  final double size;
  final double iconSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: AppIcon(
        serviceIcon(iconKey),
        size: iconSize,
        color: AppColors.primary,
      ),
    );
  }
}

/// One row on the "Our Services" page (Figma 267:1861): photo, icon,
/// title, description, price | days, chevron.
class ServiceListCard extends StatelessWidget {
  const ServiceListCard({
    super.key,
    required this.service,
    required this.onTap,
  });

  final DesignerService service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = service;
    return Semantics(
      button: true,
      label:
          '${s.title}, ${Formatters.priceRange(s.price, s.priceMax)}, '
          '${Formatters.days(s.turnaroundDays)}',
      excludeSemantics: true,
      child: Material(
        color: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.surfaceVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AppImage(s.imageUrl, width: 96, height: 96),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: ServiceIconBadge(iconKey: s.iconKey),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                size: 15,
                                weight: FontWeight.w600,
                                color: AppColors.primary,
                                height: 20 / 15,
                              ),
                            ),
                            if (s.description.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                s.description,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body(
                                  size: 11,
                                  color: AppColors.textSecondary,
                                  height: 15 / 11,
                                ),
                              ),
                            ],
                            const SizedBox(height: 4),
                            _PriceDays(service: s),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const AppIcon(
                    AppIcons.chevronRight,
                    size: 18,
                    color: AppColors.primary,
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

class _PriceDays extends StatelessWidget {
  const _PriceDays({required this.service});

  final DesignerService service;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 2,
      children: [
        Text(
          Formatters.priceRange(service.price, service.priceMax),
          style: AppText.body(
            size: 14,
            weight: FontWeight.w700,
            color: AppColors.primary,
            height: 16 / 14,
          ),
        ),
        Container(width: 1, height: 14, color: AppColors.imagePlaceholder),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppIcon(
              AppIcons.clock,
              size: 14,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              Formatters.days(service.turnaroundDays),
              style: AppText.body(
                size: 12,
                color: AppColors.textSecondary,
                height: 16 / 12,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
