import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/dashed_border.dart';
import '../../../content/domain/content_models.dart';
import '../../../content/presentation/widgets/editor_widgets.dart'
    show DraftMediaImage;

/// Dashed "Tap to upload images" box.
class PortfolioUploadZone extends StatelessWidget {
  const PortfolioUploadZone({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Tap to upload images',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: DashedBorder(
          color: AppColors.portfolioFormMuted,
          radius: 14,
          fill: AppColors.portfolioTint,
          child: SizedBox(
            height: 110,
            width: double.infinity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppIcon(
                  AppIcons.upload,
                  size: 26,
                  color: AppColors.portfolioTeal,
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap to upload images',
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w700,
                    color: AppColors.portfolioFormInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'You can choose several at once',
                  style: AppText.body(
                    size: 11,
                    color: AppColors.portfolioFormMuted,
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

/// A grid picture: already uploaded (URL) or just picked.
class PortfolioThumb extends StatelessWidget {
  const PortfolioThumb.url(String this.url, {super.key}) : media = null;
  const PortfolioThumb.draft(DraftMedia this.media, {super.key}) : url = null;

  final String? url;
  final DraftMedia? media;

  @override
  Widget build(BuildContext context) =>
      media != null ? DraftMediaImage(media) : AppImage(url);
}

/// 3-column grid of pictures, each with a remove "x".
class PortfolioImageGrid extends StatelessWidget {
  const PortfolioImageGrid({
    super.key,
    required this.count,
    required this.imageAt,
    required this.onRemove,
  });

  final int count;
  final Widget Function(int index) imageAt;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: count,
      itemBuilder: (_, i) => Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(10), child: imageAt(i)),
          Positioned(
            top: 4,
            right: 4,
            child: Semantics(
              button: true,
              label: 'Remove image ${i + 1}',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => onRemove(i),
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Colors.black12, blurRadius: 2),
                    ],
                  ),
                  child: const Center(
                    child: AppIcon(
                      AppIcons.x,
                      size: 14,
                      color: AppColors.portfolioFormInk,
                    ),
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
