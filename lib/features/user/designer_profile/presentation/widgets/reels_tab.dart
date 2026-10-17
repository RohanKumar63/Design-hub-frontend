import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../designer/content/presentation/screens/my_reels_screen.dart'
    show MoreButton;
import '../../domain/designer_profile.dart';

/// Reels tab body (Figma 182:2225): tag chips + 3-column thumbnail grid.
/// [filter] null means "All".
class ReelsTab extends StatelessWidget {
  const ReelsTab({
    super.key,
    required this.profile,
    required this.filter,
    required this.onFilter,
    required this.onReel,
    this.onMore,
  });

  final DesignerProfile profile;
  final String? filter;
  final ValueChanged<String?> onFilter;
  final ValueChanged<DesignerReel> onReel;

  /// Owner only: each tile gets a "…" menu.
  final ValueChanged<DesignerReel>? onMore;

  @override
  Widget build(BuildContext context) {
    final reels = filter == null
        ? profile.reels
        : profile.reels.where((r) => r.tag == filter).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              _Chip(
                label: 'All',
                selected: filter == null,
                onTap: () => onFilter(null),
              ),
              for (final tag in profile.reelTags) ...[
                const SizedBox(width: 8),
                _Chip(
                  label: tag,
                  selected: filter == tag,
                  onTap: () => onFilter(tag),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (reels.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: Text(
                'No reels yet.',
                style: AppText.body(size: 14, color: AppColors.textHint),
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              // Figma tiles are ~119 × 188.
              childAspectRatio: 119 / 188,
            ),
            itemCount: reels.length,
            itemBuilder: (_, i) {
              final r = reels[i];
              final tile = Semantics(
                button: true,
                label: '${r.title}, ${Formatters.compactCount(r.views)} views',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => onReel(r),
                  // As in Figma: full width, 118% height, centred, so the
                  // top and bottom edges (baked-in view count) are cropped.
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        LayoutBuilder(
                          builder: (_, c) => OverflowBox(
                            maxHeight: c.maxHeight * 1.18,
                            child: AppImage(
                              r.thumbnailUrl,
                              width: c.maxWidth,
                              height: c.maxHeight * 1.18,
                              fit: BoxFit.fill,
                            ),
                          ),
                        ),
                        if (onMore != null) ...[
                          if (r.isPinned)
                            const Positioned(
                              top: 6,
                              left: 6,
                              child: AppIcon(
                                AppIcons.pin,
                                size: 14,
                                color: AppColors.surface,
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
              if (onMore == null) return tile;
              return Stack(
                fit: StackFit.expand,
                children: [
                  tile,
                  Positioned(
                    top: 5,
                    right: 5,
                    child: MoreButton(onTap: () => onMore!(r), label: r.title),
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: AppText.body(
                size: 13,
                weight: FontWeight.w500,
                color: selected ? AppColors.background : AppColors.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
