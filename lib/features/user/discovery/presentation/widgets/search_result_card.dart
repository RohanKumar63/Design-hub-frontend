import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/discovery_models.dart';
import 'home_cards.dart';
import '../../../../../app/di/services.dart';
import '../../../wishlist/presentation/wishlist_heart.dart';
import '../../../wishlist/presentation/wishlist_store.dart';

/// Row card in the search results list (Figma 173:913).
class SearchResultCard extends StatefulWidget {
  const SearchResultCard({super.key, required this.designer, this.onTap});

  final DesignerSummary designer;
  final VoidCallback? onTap;

  @override
  State<SearchResultCard> createState() => _SearchResultCardState();
}

class _SearchResultCardState extends State<SearchResultCard> {
  /// The app-wide wishlist decides the heart, so it matches every screen.
  WishlistStore get _wishlist => Services.instance.wishlist;
  bool get _saved => _wishlist.isSaved(widget.designer.id);

  @override
  void initState() {
    super.initState();
    _wishlist.addListener(_refresh);
    _wishlist.ensureLoaded().ignore();
  }

  @override
  void dispose() {
    _wishlist.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.designer;
    final meta = AppText.body(
      size: 11,
      color: AppColors.textSecondary,
      height: 14 / 11,
    );
    return Semantics(
      button: true,
      label: d.name,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.surfaceVariant),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AppImage(
                    d.imageUrl,
                    width: 90,
                    height: 95,
                    semanticLabel: '${d.name} storefront',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            d.name,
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
                        Semantics(
                          button: true,
                          label: _saved
                              ? 'Remove ${d.name} from saved'
                              : 'Save ${d.name}',
                          child: GestureDetector(
                            onTap: () => toggleWishlist(context, d.id),
                            behavior: HitTestBehavior.opaque,
                            child: SizedBox(
                              width: 30,
                              height: 24,
                              child: Center(
                                child: AppIcon(
                                  _saved
                                      ? AppIcons.heartFilled
                                      : AppIcons.heart,
                                  size: 22,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    // Promoted results must always be labelled (PRD §10).
                    if (d.isPromoted) ...[
                      const SizedBox(height: 4),
                      const SponsoredBadge(),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIcon(
                              AppIcons.starFilled,
                              size: 14,
                              color: AppColors.secondaryFill,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              Formatters.ratingWithReviews(
                                d.rating,
                                d.reviewCount,
                              ),
                              style: meta,
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIcon(
                              AppIcons.mapPin,
                              size: 13,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              Formatters.distanceShort(d.distanceKm),
                              style: meta,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 5,
                            children: [
                              for (final tag in d.tags) _Tag(label: tag),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        AppIcon(
                          AppIcons.chevronRight,
                          size: 18,
                          color: AppColors.primary,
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

class _Tag extends StatelessWidget {
  const _Tag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: AppText.body(
          size: 10,
          weight: FontWeight.w500,
          color: AppColors.textBody,
          height: 14 / 10,
        ),
      ),
    );
  }
}
