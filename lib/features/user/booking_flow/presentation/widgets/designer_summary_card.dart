import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../designer_profile/domain/designer_profile.dart';
import '../../../designer_profile/presentation/widgets/profile_header.dart';

/// Designer strip on the booking pages: logo, name, rating, area and a
/// storefront picture on the right.
class DesignerSummaryCard extends StatelessWidget {
  const DesignerSummaryCard({
    super.key,
    required this.profile,
    this.height = 88,
    this.logoSize = 56,
    this.imageWidth = 110,
    this.showDistance = true,
  });

  final DesignerProfile profile;
  final double height;
  final double logoSize;
  final double imageWidth;

  /// The booking page shows "area • 1.2 km"; the confirmation only the area.
  final bool showDistance;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final locationStyle = AppText.body(
      size: 10,
      color: AppColors.textSecondary,
      height: 13 / 10,
    );
    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const SizedBox(width: 10),
          DesignerLogo(name: p.name, logoUrl: p.logoUrl, size: logoSize),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.heading(
                          size: 16,
                          weight: FontWeight.w600,
                          color: AppColors.primary,
                          height: 20 / 16,
                        ),
                      ),
                    ),
                    if (p.isVerified) ...[
                      const SizedBox(width: 5),
                      SvgPicture.asset(
                        AppIcons.verified,
                        width: 15,
                        height: 15,
                        semanticsLabel: 'Verified',
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    AppIcon(
                      AppIcons.starFilled,
                      size: 13,
                      color: AppColors.secondaryFill,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      Formatters.rating(p.rating),
                      style: AppText.body(
                        size: 11,
                        weight: FontWeight.w600,
                        color: AppColors.primary,
                        height: 14 / 11,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '(${Formatters.reviews(p.reviewCount)})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 11,
                          color: AppColors.textSecondary,
                          height: 14 / 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    AppIcon(
                      AppIcons.mapPin,
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    // The area gives way first; the distance always shows.
                    Flexible(
                      child: Text(
                        p.area,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: locationStyle,
                      ),
                    ),
                    if (showDistance)
                      Text(
                        ' • ${Formatters.distanceShort(p.distanceKm)}',
                        maxLines: 1,
                        style: locationStyle,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AppImage(
            p.bannerUrl,
            width: imageWidth,
            height: height,
            semanticLabel: '${p.name} showroom',
          ),
        ],
      ),
    );
  }
}
