import 'package:flutter/material.dart';

import '../../app/theme/app_animations.dart';
import '../../app/theme/app_colors.dart';
import '../constants/app_icons.dart';
import 'app_icon.dart';

/// The big white heart over the photo after a double tap: pops in with a
/// little overshoot, holds, then fades and floats up. With reduced motion
/// it only fades in and out.
class LikeBurst extends StatefulWidget {
  const LikeBurst({super.key, required this.trigger, this.size = 96});

  /// Starts the animation whenever it changes (0 = never played).
  final int trigger;

  /// Heart size (feed photo 96, full-screen reel larger).
  final double size;

  @override
  State<LikeBurst> createState() => LikeBurstState();
}

class LikeBurstState extends State<LikeBurst>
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
  void didUpdateWidget(LikeBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger) _c.forward(from: 0);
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
          child: Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Soft shadow so the white heart shows on light photos.
                Opacity(
                  opacity: 0.25,
                  child: AppIcon(
                    AppIcons.heartFilled,
                    size: widget.size + 8,
                    color: AppColors.primaryDark,
                  ),
                ),
                AppIcon(
                  AppIcons.heartFilled,
                  size: widget.size,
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
