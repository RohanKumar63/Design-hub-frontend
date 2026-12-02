import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/utils/text_scale.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/responsive.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../../../../core/widgets/state_views.dart';
import '../../domain/discovery_models.dart';
import '../../domain/discovery_repository.dart';

/// Home → Explore by Style → See all: every style as a photo tile with the
/// number of designers near the customer. A tile opens the designers for
/// that style (search results).
class AllStylesScreen extends StatefulWidget {
  const AllStylesScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services].
  final DiscoveryRepository? repository;

  @override
  State<AllStylesScreen> createState() => _AllStylesScreenState();
}

class _AllStylesScreenState extends State<AllStylesScreen> {
  DiscoveryRepository get _repo =>
      widget.repository ?? Services.instance.discovery;

  late Future<List<StyleCategory>> _styles = _load();

  Future<List<StyleCategory>> _load() =>
      _repo.loadStyleCategories(city: Session.city);

  void _retry() => setState(() {
    _styles = _load();
  });

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      // In the Home tab: keep the grid clear of the bottom bar.
      inDesignerShell: true,
      title: 'Explore by Style',
      subtitle: 'Find designers for every look and occasion.',
      children: [
        AsyncView<List<StyleCategory>>(
          future: _styles,
          onRetry: _retry,
          errorMessage: 'Could not load styles.',
          builder: (context, styles) {
            if (styles.isEmpty) {
              return const EmptyState(
                icon: AppIcons.sparkles,
                message: 'No styles to show yet.',
              );
            }
            return LayoutBuilder(
              builder: (context, box) {
                const gap = 12.0;
                final cols = Responsive.gridColumns(
                  box.maxWidth,
                  mobile: 2,
                  tablet: 3,
                  largeTablet: 4,
                );
                final w = (box.maxWidth - gap * (cols - 1)) / cols;
                final h = w * 1.25 + 24 * (textGrowth(context) - 1);
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final s in styles)
                      SizedBox(
                        width: w,
                        height: h,
                        child: _StyleTile(
                          style: s,
                          onTap: () => context.push(
                            AppRoutes.searchResults,
                            extra: s.tag.isNotEmpty ? s.tag : s.name,
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _StyleTile extends StatelessWidget {
  const _StyleTile({required this.style, required this.onTap});

  final StyleCategory style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = style.designerCount;
    final countText = count == null
        ? null
        : count == 0
        ? 'No designers yet'
        : '$count ${count == 1 ? 'designer' : 'designers'}';
    return Semantics(
      button: true,
      label: [style.name, ?countText].join(', '),
      excludeSemantics: true,
      child: Material(
        color: AppColors.imagePlaceholder,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppImage(
                style.imageUrl,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.3),
              ),
              // Fade so the name reads on any photo.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, AppColors.scrimStrong],
                    stops: [0.5, 1],
                  ),
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      style.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 15,
                        weight: FontWeight.w700,
                        color: AppColors.onPrimary,
                      ),
                    ),
                    if (countText != null)
                      Text(
                        countText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 11,
                          color: AppColors.onScrimMuted,
                        ),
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
