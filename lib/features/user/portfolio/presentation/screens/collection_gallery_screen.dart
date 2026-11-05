import '../../../../../app/di/services.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/photo_viewer.dart';
import '../../domain/portfolio_models.dart';
import '../../domain/portfolio_repository.dart';

/// Collection gallery (Figma 493:558): a white sheet over the dimmed
/// portfolio page with the collection's photos in three columns.
class CollectionGalleryScreen extends StatefulWidget {
  const CollectionGalleryScreen({
    super.key,
    required this.designerId,
    required this.collectionId,
    this.repository,
  });

  final String designerId;
  final String collectionId;

  /// `null` = the app-wide one from [Services] (mock or API).
  final PortfolioRepository? repository;

  @override
  State<CollectionGalleryScreen> createState() =>
      _CollectionGalleryScreenState();
}

class _CollectionGalleryScreenState extends State<CollectionGalleryScreen> {
  PortfolioRepository get _repository =>
      widget.repository ?? Services.instance.portfolio;

  late Future<PortfolioCollection> _collection = _load();

  Future<PortfolioCollection> _load() =>
      _repository.loadCollection(widget.designerId, widget.collectionId);

  void _retry() => setState(() {
    _collection = _load();
  });

  void _close() => context.canPop()
      ? context.pop()
      : context.go(AppRoutes.portfolio(widget.designerId));

  @override
  Widget build(BuildContext context) {
    // Leaves a strip of the page behind visible, like the Figma sheet.
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
        padding: EdgeInsets.only(top: top),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          child: ColoredBox(
            color: AppColors.surface,
            child: FutureBuilder<PortfolioCollection>(
              future: _collection,
              builder: (context, snapshot) {
                final c = snapshot.data;
                return Column(
                  children: [
                    _Header(
                      title: c == null ? '' : '${c.title} Collection',
                      subtitle: c == null ? '' : '${c.photoCount} Photos',
                      onBack: _close,
                      onClose: _close,
                    ),
                    Expanded(
                      child: switch (snapshot.connectionState) {
                        ConnectionState.done when snapshot.hasError =>
                          _ErrorState(onRetry: _retry),
                        ConnectionState.done => _Gallery(collection: c!),
                        _ => const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.subtitle,
    required this.onBack,
    required this.onClose,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBack;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 82,
      child: Stack(
        children: [
          Positioned(
            left: 12,
            top: 12,
            child: _IconButton(
              icon: AppIcons.chevronLeft,
              label: 'Back',
              size: 22,
              onTap: onBack,
            ),
          ),
          Positioned(
            right: 12,
            top: 12,
            child: _IconButton(
              icon: AppIcons.x,
              label: 'Close',
              size: 18,
              onTap: onClose,
            ),
          ),
          Positioned.fill(
            top: 17,
            left: 56,
            right: 56,
            child: Column(
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.heading(
                    size: 22,
                    weight: FontWeight.w700,
                    color: AppColors.primary,
                    height: 28 / 22,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: AppText.body(
                    size: 13,
                    color: AppColors.textSecondary,
                    height: 19 / 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.icon,
    required this.label,
    required this.size,
    required this.onTap,
  });

  final String icon;
  final String label;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: AppIcon(icon, size: size, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({required this.collection});

  final PortfolioCollection collection;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final urls = collection.photoUrls;
    if (urls.isEmpty) {
      return Center(
        child: Text(
          'No photos yet.',
          style: AppText.body(size: 14, color: AppColors.textHint),
        ),
      );
    }
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(15, 0, 12, bottom + 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 6.57,
        crossAxisSpacing: 6.57,
        // 133.5 x 164 tiles.
        childAspectRatio: 133.5 / 164,
      ),
      itemCount: urls.length,
      // Tap a photo to see it full screen.
      itemBuilder: (context, i) => Semantics(
        button: true,
        label: '${collection.title} photo ${i + 1}',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => showPhotoViewer(
            context,
            photos: urls,
            initialIndex: i,
            title: collection.title,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9.85),
            child: AppImage(urls[i]),
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Text(
            'Something went wrong.',
            style: AppText.body(size: 14, color: AppColors.textHint),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'Retry',
              style: AppText.body(
                size: 14,
                weight: FontWeight.w600,
                color: AppColors.secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
