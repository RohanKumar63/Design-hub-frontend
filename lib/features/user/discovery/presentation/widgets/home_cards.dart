import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/discovery_models.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';

/// "Reels for You" thumbnail (100 x 150) with view count and caption.
class ReelPreviewCard extends StatelessWidget {
  const ReelPreviewCard({super.key, required this.reel, this.onTap});

  final ReelPreview reel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Reel ${reel.title} by ${reel.designerName}',
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 100,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 150,
                  width: 100,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppImage(reel.thumbnailUrl, semanticLabel: reel.title),
                      const ColoredBox(color: AppColors.scrimLight),
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: Row(
                          children: [
                            AppIcon(
                              AppIcons.play,
                              size: 12,
                              color: AppColors.surface,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              Formatters.compactCount(reel.views),
                              style: AppText.body(
                                size: 11,
                                weight: FontWeight.w600,
                                color: AppColors.surface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                reel.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(
                  size: 11,
                  weight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              Text(
                reel.designerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(size: 10, color: AppColors.textHint),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tall "Top Designers" card (190 wide).
class TopDesignerCard extends StatelessWidget {
  const TopDesignerCard({super.key, required this.designer, this.onTap});

  final DesignerSummary designer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: designer.name,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 190,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 240,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppImage(designer.imageUrl, semanticLabel: designer.name),
                      const ColoredBox(color: AppColors.scrim),
                      if (designer.isPromoted)
                        const Positioned(
                          top: 10,
                          left: 10,
                          child: SponsoredBadge(),
                        ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              designer.city.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                size: 10,
                                weight: FontWeight.w700,
                                color: AppColors.surface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              designer.name.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.heading(
                                size: 14,
                                weight: FontWeight.w700,
                                color: AppColors.surface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const AppIcon(
                    AppIcons.starFilled,
                    size: 12,
                    color: AppColors.secondaryFill,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${Formatters.rating(designer.rating)} '
                      '(${Formatters.reviews(designer.reviewCount)}) • '
                      '${Formatters.distance(designer.distanceKm)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 10,
                        weight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final tag in designer.tags)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        tag,
                        style: AppText.body(
                          size: 10,
                          weight: FontWeight.w600,
                          color: AppColors.textBody,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal "Nearby Designers" row card with a favourite toggle.
class NearbyDesignerCard extends StatefulWidget {
  const NearbyDesignerCard({super.key, required this.designer, this.onTap});

  final DesignerSummary designer;
  final VoidCallback? onTap;

  @override
  State<NearbyDesignerCard> createState() => _NearbyDesignerCardState();
}

class _NearbyDesignerCardState extends State<NearbyDesignerCard> {
  // TODO(confirm): persist via the favourites repository; guests get a login prompt.
  bool _favorite = false;

  @override
  Widget build(BuildContext context) {
    final designer = widget.designer;
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AppImage(
                designer.imageUrl,
                width: 80,
                height: 80,
                semanticLabel: designer.name,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          designer.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 13,
                            weight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      if (designer.isPromoted) const SponsoredBadge(),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const AppIcon(
                        AppIcons.starFilled,
                        size: 12,
                        color: AppColors.secondaryFill,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        Formatters.rating(designer.rating),
                        style: AppText.body(
                          size: 11,
                          weight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '(${Formatters.reviews(designer.reviewCount)}) • '
                          '${Formatters.distance(designer.distanceKm)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 11,
                            color: AppColors.textHint,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final tag in designer.tags)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            tag,
                            style: AppText.body(
                              size: 10,
                              weight: FontWeight.w600,
                              color: AppColors.textBody,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: _favorite ? 'Remove from favourites' : 'Add to favourites',
              child: GestureDetector(
                onTap: () => setState(() => _favorite = !_favorite),
                child: Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    shape: BoxShape.circle,
                  ),
                  child: _favorite
                      ? const AppIcon(
                          AppIcons.heartFilled,
                          size: 18,
                          color: AppColors.like,
                        )
                      : AppIcon(
                          AppIcons.heart,
                          size: 18,
                          color: AppColors.textHint,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
