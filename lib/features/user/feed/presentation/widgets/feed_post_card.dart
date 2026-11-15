import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../app/theme/app_animations.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/feed_models.dart';

/// One post in the feed: author row, photo carousel, likes / save, caption
/// and hashtags (Figma 515:1139).
class FeedPostCard extends StatefulWidget {
  const FeedPostCard({
    super.key,
    required this.post,
    required this.onAuthor,
    required this.onMore,
    this.onLike,
    this.onSave,
  });

  final FeedPost post;
  final VoidCallback onAuthor;
  final VoidCallback onMore;

  /// Sends the new like state to the server; returns false when it failed
  /// (the card then puts the old state back).
  final Future<bool> Function(bool liked)? onLike;
  final Future<bool> Function(bool saved)? onSave;

  @override
  State<FeedPostCard> createState() => _FeedPostCardState();
}

class _FeedPostCardState extends State<FeedPostCard> {
  late bool _liked = widget.post.liked;
  late bool _saved = widget.post.saved;
  int _page = 0;

  /// Bumped on every double tap; the big heart replays when it changes.
  int _burst = 0;

  /// Double-tap the photo: always likes (never unlikes, like Instagram)
  /// and plays the big heart, even when the post was already liked.
  void _doubleTapLike() {
    HapticFeedback.lightImpact();
    setState(() => _burst++);
    if (!_liked) _toggleLike();
  }

  /// Optimistic: flips at once, rolls back if the server refuses.
  Future<void> _toggleLike() async {
    final next = !_liked;
    setState(() => _liked = next);
    final ok = await (widget.onLike?.call(next) ?? Future.value(true));
    if (!ok && mounted) setState(() => _liked = !next);
  }

  Future<void> _toggleSave() async {
    final next = !_saved;
    setState(() => _saved = next);
    final ok = await (widget.onSave?.call(next) ?? Future.value(true));
    if (!ok && mounted) setState(() => _saved = !next);
  }

  int get _likeCount =>
      widget.post.likeCount + (_liked ? 1 : 0) - (widget.post.liked ? 1 : 0);

  @override
  Widget build(BuildContext context) {
    final p = widget.post;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(post: p, onAuthor: widget.onAuthor, onMore: widget.onMore),
          _Media(
            post: p,
            page: _page,
            onPage: (i) => setState(() => _page = i),
            burst: _burst,
            onDoubleTap: _doubleTapLike,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 7, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 19,
                  child: Row(
                    children: [
                      _ToggleIcon(
                        label: _liked ? 'Unlike' : 'Like',
                        selected: _liked,
                        asset: _liked ? AppIcons.heartFilled : AppIcons.heart,
                        color: AppColors.like,
                        onTap: _toggleLike,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        Formatters.compactCount(_likeCount),
                        style: AppText.body(
                          size: 10,
                          color: AppColors.textPrimary,
                          height: 10 / 8,
                        ),
                      ),
                      const Spacer(),
                      _ToggleIcon(
                        label: _saved ? 'Remove from saved' : 'Save',
                        selected: _saved,
                        asset: _saved
                            ? AppIcons.bookmarkFilled
                            : AppIcons.bookmark,
                        color: AppColors.primary,
                        onTap: _toggleSave,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  p.title,
                  style: AppText.heading(
                    size: 16,
                    weight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    height: 20 / 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  p.caption,
                  style: AppText.body(
                    size: 10,
                    color: AppColors.textPrimary,
                    height: 10 / 8,
                  ),
                ),
                if (p.tags.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    children: [for (final t in p.tags) _Tag(t)],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.post,
    required this.onAuthor,
    required this.onMore,
  });

  final FeedPost post;
  final VoidCallback onAuthor;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label: 'Open ${post.handle}',
                child: GestureDetector(
                  onTap: onAuthor,
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    children: [
                      ClipOval(
                        child: AppImage(
                          post.avatarUrl,
                          width: 34,
                          height: 34,
                          semanticLabel: post.handle,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              post.handle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                size: 10,
                                weight: FontWeight.w500,
                                color: AppColors.textPrimary,
                                height: 14 / 10,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              [
                                Formatters.timeAgo(post.createdAt),
                                if (post.distanceText.isNotEmpty)
                                  post.distanceText,
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                size: 10,
                                color: AppColors.textSecondary,
                                height: 10 / 8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: 'More options',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onMore,
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  width: 32,
                  height: 44,
                  child: Center(
                    child: AppIcon(
                      AppIcons.ellipsisVertical,
                      size: 18,
                      color: AppColors.textHint,
                    ),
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

class _Media extends StatelessWidget {
  const _Media({
    required this.post,
    required this.page,
    required this.onPage,
    required this.burst,
    required this.onDoubleTap,
  });

  final FeedPost post;
  final int page;
  final ValueChanged<int> onPage;

  /// Changes on each double tap (replays the heart).
  final int burst;
  final VoidCallback onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final urls = post.mediaUrls;
    return AspectRatio(
      aspectRatio: post.mediaAspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Double tap anywhere on the photo likes it; swiping still
            // pages through the photos.
            GestureDetector(
              onDoubleTap: onDoubleTap,
              child: PageView.builder(
                itemCount: urls.isEmpty ? 1 : urls.length,
                onPageChanged: onPage,
                itemBuilder: (_, i) => AppImage(
                  urls.isEmpty ? null : urls[i],
                  semanticLabel: '${post.title} by ${post.handle}',
                ),
              ),
            ),
            Positioned.fill(child: _LikeBurst(trigger: burst)),
            if (urls.length > 1)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  height: 28,
                  constraints: const BoxConstraints(minWidth: 33),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.scrimStrong,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '${page + 1}/${urls.length}',
                    style: AppText.body(
                      size: 10,
                      weight: FontWeight.w500,
                      color: AppColors.surface,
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

class _ToggleIcon extends StatefulWidget {
  const _ToggleIcon({
    required this.label,
    required this.selected,
    required this.asset,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final String asset;
  final Color color;
  final VoidCallback onTap;

  @override
  State<_ToggleIcon> createState() => _ToggleIconState();
}

/// Bumps only when it turns on (a like from the button or a double tap),
/// not for posts that were already liked when the feed opened.
class _ToggleIconState extends State<_ToggleIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bump = AnimationController(
    vsync: this,
    duration: AppAnimations.likeBump,
    value: 1,
  );

  late final Animation<double> _scale = Tween(
    begin: 1.35,
    end: 1.0,
  ).chain(CurveTween(curve: Curves.easeOutBack)).animate(_bump);

  @override
  void didUpdateWidget(_ToggleIcon old) {
    super.didUpdateWidget(old);
    if (widget.selected &&
        !old.selected &&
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
    return Semantics(
      button: true,
      toggled: widget.selected,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: ScaleTransition(
          scale: _scale,
          child: AppIcon(widget.asset, size: 18, color: widget.color),
        ),
      ),
    );
  }
}

/// The big white heart over the photo after a double tap: pops in with a
/// little overshoot, holds, then fades and floats up. With reduced motion
/// it only fades in and out.
class _LikeBurst extends StatefulWidget {
  const _LikeBurst({required this.trigger});

  /// Starts the animation whenever it changes (0 = never played).
  final int trigger;

  @override
  State<_LikeBurst> createState() => _LikeBurstState();
}

class _LikeBurstState extends State<_LikeBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppAnimations.likeBurst,
  );

  // 0–30 % grow past full size, 30–45 % settle, hold, 75–100 % fade out.
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.2,
        end: 1.2,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.2,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 15,
    ),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 55),
  ]).animate(_c);

  late final Animation<double> _opacity = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 15),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 60),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 25),
  ]).animate(_c);

  late final Animation<double> _rise = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.75, 1, curve: Curves.easeIn),
  );

  @override
  void didUpdateWidget(_LikeBurst old) {
    super.didUpdateWidget(old);
    if (widget.trigger != old.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = AppAnimations.reduceMotion(context);
    // Decorative: the like itself is announced by the Like button.
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            if (!_c.isAnimating) return const SizedBox.shrink();
            return Opacity(
              opacity: _opacity.value,
              child: Transform.translate(
                offset: Offset(0, still ? 0 : -24 * _rise.value),
                child: Transform.scale(
                  scale: still ? 1 : _scale.value,
                  child: child,
                ),
              ),
            );
          },
          child: const Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Soft shadow so the white heart shows on light photos.
                Opacity(
                  opacity: 0.25,
                  child: AppIcon(
                    AppIcons.heartFilled,
                    size: 104,
                    color: AppColors.primaryDark,
                  ),
                ),
                AppIcon(
                  AppIcons.heartFilled,
                  size: 96,
                  color: AppColors.onPrimary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '#$text',
        style: AppText.body(size: 10, color: AppColors.primary, height: 10 / 8),
      ),
    );
  }
}
