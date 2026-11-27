import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_animations.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/like_burst.dart';
import '../../domain/reel.dart';
import 'reel_video.dart';

/// One full-screen reel: video (over its poster), sound and like buttons,
/// designer, caption, audio and "View Store". Only the [active] reel plays.
///
/// [onLike] `null` hides the like button (a designer viewing their own
/// reels sees the count only). [onViewStore] `null` hides the store button.
///
/// Double-tap the video: likes the reel if it was not (never unliked). The
/// big heart then comes from the screen ([heartTrigger]); on a reel that is
/// already liked it pops at once, like Instagram.
class ReelView extends StatefulWidget {
  const ReelView({
    super.key,
    required this.reel,
    required this.bottomInset,
    this.active = true,
    this.onLike,
    this.onDesigner,
    this.onViewStore,
    this.onMore,
    this.heartTrigger = 0,
  });

  /// The screen plays the big heart after a like by changing this (it
  /// skips the heart when the "+1 Coin Earned!" popup shows instead).
  final int heartTrigger;

  final Reel reel;

  /// Space kept clear at the bottom (system bar, or the floating nav).
  final double bottomInset;

  /// The page on screen; the others stay paused on their poster.
  final bool active;
  final VoidCallback? onLike;
  final VoidCallback? onDesigner;
  final VoidCallback? onViewStore;
  final VoidCallback? onMore;

  @override
  State<ReelView> createState() => _ReelViewState();
}

class _ReelViewState extends State<ReelView> {
  /// Bumped on a double tap of an already-liked reel.
  int _burst = 0;

  void _doubleTapLike() {
    final like = widget.onLike;
    if (like == null) return; // own reels: no likes
    HapticFeedback.lightImpact();
    if (widget.reel.isLiked) {
      setState(() => _burst++);
    } else {
      like(); // the screen plays the heart (or the coin popup)
    }
  }

  @override
  Widget build(BuildContext context) {
    final reel = widget.reel;
    final bottomInset = widget.bottomInset;
    final onLike = widget.onLike;
    final onDesigner = widget.onDesigner;
    final onViewStore = widget.onViewStore;
    final onMore = widget.onMore;
    return Stack(
      fit: StackFit.expand,
      children: [
        ReelVideo(
          posterUrl: reel.posterUrl,
          videoUrl: reel.videoUrl,
          active: widget.active,
          semanticLabel: reel.caption,
          onDoubleTap: onLike == null ? null : _doubleTapLike,
        ),
        // The big heart after a double tap (over the video, under the text).
        Positioned.fill(
          child: LikeBurst(trigger: _burst + widget.heartTrigger, size: 120),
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
                    _LikeButton(reel: reel, onTap: onLike),
                    // Sound on / off under the like button.
                    if (reel.videoUrl != null) ...[
                      const SizedBox(height: 14),
                      const ReelMuteButton(),
                    ],
                    if (onMore != null) ...[
                      const SizedBox(height: 10),
                      _ReelMoreButton(onTap: onMore),
                    ],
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
                _ViewStoreButton(onTap: onViewStore),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LikeButton extends StatefulWidget {
  const _LikeButton({required this.reel, required this.onTap});

  final Reel reel;
  final VoidCallback? onTap;

  @override
  State<_LikeButton> createState() => _LikeButtonState();
}

/// Pops when the reel turns liked (button or double tap).
class _LikeButtonState extends State<_LikeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bump = AnimationController(
    vsync: this,
    duration: AppAnimations.likeBump,
    value: 1,
  );

  late final Animation<double> _scale = Tween(
    begin: 1.4,
    end: 1.0,
  ).chain(CurveTween(curve: Curves.easeOutBack)).animate(_bump);

  @override
  void didUpdateWidget(_LikeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reel.isLiked &&
        !oldWidget.reel.isLiked &&
        !AppAnimations.reduceMotion(context)) {
      _bump.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _bump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reel = widget.reel;
    final onTap = widget.onTap;
    final count = Text(
      Formatters.compactCount(reel.likeCount),
      style: AppText.body(
        size: 12,
        weight: FontWeight.w600,
        color: AppColors.surface,
      ),
    );
    final icon = ScaleTransition(
      scale: _scale,
      child: AppIcon(
        reel.isLiked ? AppIcons.heartFilled : AppIcons.heart,
        size: 28,
        color: reel.isLiked ? AppColors.like : AppColors.surface,
      ),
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
                    [
                      if (reel.designerHandle.isNotEmpty)
                        '@${reel.designerHandle}',
                      if (reel.distanceText.isNotEmpty) reel.distanceText,
                    ].join(' · '),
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
  const ReelsTopBar({super.key, required this.onBack, required this.onMore});

  final VoidCallback onBack;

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
              children: const [_Tab(label: 'Reels', selected: true)],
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
  const _Tab({required this.label, required this.selected});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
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
    );
  }
}

class _ReelMoreButton extends StatelessWidget {
  const _ReelMoreButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'More options',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: const SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.scrim,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: EdgeInsets.all(8),
                child: AppIcon(
                  AppIcons.ellipsis,
                  size: 20,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
