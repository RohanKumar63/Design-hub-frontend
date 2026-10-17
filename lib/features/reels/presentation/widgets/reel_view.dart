import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/app_image.dart';
import '../../domain/reel.dart';
import 'reel_video.dart';

/// One full-screen reel: video (over its poster), sound and like buttons,
/// designer, caption, audio and "View Store". Only the [active] reel plays.
///
/// [onLike] `null` hides the like button (a designer viewing their own
/// reels sees the count only). [onViewStore] `null` hides the store button.
class ReelView extends StatelessWidget {
  const ReelView({
    super.key,
    required this.reel,
    required this.bottomInset,
    this.active = true,
    this.onLike,
    this.onDesigner,
    this.onViewStore,
  });

  final Reel reel;

  /// Space kept clear at the bottom (system bar, or the floating nav).
  final double bottomInset;

  /// The page on screen; the others stay paused on their poster.
  final bool active;
  final VoidCallback? onLike;
  final VoidCallback? onDesigner;
  final VoidCallback? onViewStore;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ReelVideo(
          posterUrl: reel.posterUrl,
          videoUrl: reel.videoUrl,
          active: active,
          semanticLabel: reel.caption,
          onDoubleTap: reel.isLiked ? null : onLike,
        ),
        // Shading so the white text stays readable on light photos.
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.scrim,
                  Colors.transparent,
                  Colors.transparent,
                  AppColors.scrimStrong,
                ],
                stops: [0, 0.2, 0.5, 1],
              ),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: bottomInset + 10,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Column(
                  children: [
                    if (reel.videoUrl != null) ...[
                      const ReelMuteButton(),
                      const SizedBox(height: 14),
                    ],
                    _LikeButton(reel: reel, onTap: onLike),
                  ],
                ),
              ),
              const SizedBox(height: 36),
              _DesignerRow(reel: reel, onTap: onDesigner),
              const SizedBox(height: 10),
              _Caption(reel: reel),
              const SizedBox(height: 10),
              _AudioPill(title: reel.audioTitle),
              if (onViewStore != null) ...[
                const SizedBox(height: 40),
                _ViewStoreButton(onTap: onViewStore!),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LikeButton extends StatelessWidget {
  const _LikeButton({required this.reel, required this.onTap});

  final Reel reel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final count = Text(
      Formatters.compactCount(reel.likeCount),
      style: AppText.body(
        size: 12,
        weight: FontWeight.w600,
        color: AppColors.surface,
      ),
    );
    final icon = AppIcon(
      reel.isLiked ? AppIcons.heartFilled : AppIcons.heart,
      size: 28,
      color: reel.isLiked ? AppColors.like : AppColors.surface,
    );
    return Semantics(
      button: onTap != null,
      selected: reel.isLiked,
      label: '${Formatters.compactCount(reel.likeCount)} likes',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(children: [icon, const SizedBox(height: 4), count]),
        ),
      ),
    );
  }
}

class _DesignerRow extends StatelessWidget {
  const _DesignerRow({required this.reel, required this.onTap});

  final Reel reel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.onPrimary, width: 1.5),
              ),
              child: ClipOval(child: AppImage(reel.designerAvatarUrl)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          reel.designerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.heading(
                            size: 18,
                            weight: FontWeight.w600,
                            color: AppColors.surface,
                          ),
                        ),
                      ),
                      if (reel.isVerified) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 14,
                          height: 14,
                          decoration: const BoxDecoration(
                            color: AppColors.onScrimMuted,
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: AppIcon(
                              AppIcons.check,
                              size: 10,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '@${reel.designerHandle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      size: 12,
                      color: AppColors.onScrimMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption({required this.reel});

  final Reel reel;

  @override
  Widget build(BuildContext context) {
    final style = AppText.body(
      size: 13,
      color: AppColors.onPrimary,
      height: 1.55,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (reel.caption.isNotEmpty)
          Text(
            reel.caption,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        if (reel.hashtags.isNotEmpty)
          Text(
            reel.hashtags.map((h) => '#$h').join(' '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
      ],
    );
  }
}

class _AudioPill extends StatelessWidget {
  const _AudioPill({required this.title});

  final String? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.scrim,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.onScrimLine),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppIcon(AppIcons.music, size: 16, color: AppColors.onPrimary),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 180),
            child: Text(
              title?.isNotEmpty ?? false ? title! : 'Original Audio',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                size: 12,
                weight: FontWeight.w500,
                color: AppColors.surface,
              ),
            ),
          ),
          Container(
            width: 1,
            height: 18,
            margin: const EdgeInsets.symmetric(horizontal: 9),
            color: AppColors.onScrimLine,
          ),
          const AppIcon(
            AppIcons.audioLines,
            size: 16,
            color: AppColors.onPrimary,
          ),
        ],
      ),
    );
  }
}

class _ViewStoreButton extends StatelessWidget {
  const _ViewStoreButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'View Store',
      excludeSemantics: true,
      child: Material(
        color: AppColors.primary,
        shape: const StadiumBorder(
          side: BorderSide(color: AppColors.onPrimary),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 52,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Spacer(),
                  const AppIcon(
                    AppIcons.store,
                    size: 18,
                    color: AppColors.onPrimary,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'View Store',
                    style: AppText.body(
                      size: 14,
                      weight: FontWeight.w500,
                      color: AppColors.surface,
                    ),
                  ),
                  const Spacer(),
                  const AppIcon(
                    AppIcons.arrowRight,
                    size: 16,
                    color: AppColors.surface,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Back · Reels/Posts · more, drawn above the reel pages.
class ReelsTopBar extends StatelessWidget {
  const ReelsTopBar({
    super.key,
    required this.onBack,
    required this.onPosts,
    required this.onMore,
  });

  final VoidCallback onBack;
  final VoidCallback onPosts;

  /// `null` hides the button (nothing to act on, e.g. no reels).
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          _RoundButton(
            icon: AppIcons.chevronLeft,
            tooltip: 'Back',
            onTap: onBack,
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const _Tab(label: 'Reels', selected: true),
                const SizedBox(width: 12),
                _Tab(label: 'Posts', selected: false, onTap: onPosts),
              ],
            ),
          ),
          if (onMore != null)
            _RoundButton(
              icon: AppIcons.ellipsis,
              tooltip: 'More options',
              onTap: onMore!,
            )
          else
            const SizedBox(width: 40),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final String icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: AppIcon(icon, size: 20, color: AppColors.primaryDark),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.selected, this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppText.body(
                  size: 13,
                  weight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? AppColors.surface : AppColors.onScrimMuted,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: 68,
                height: 2,
                color: selected ? AppColors.surface : Colors.transparent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
