import 'package:flutter/material.dart';

import '../../app/theme/app_animations.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../constants/app_images.dart';
import 'app_logo.dart';

/// Opening animation over the app, drawn in code from the crisp wordmark:
///
/// 1. the wordmark is revealed left to right with a soft edge (like a
///    thread being stitched) while it settles from 94 % to full size;
/// 2. a thin gold rule draws out from the centre under it;
/// 3. the tagline rises in, and a faint sheen passes over the logo;
/// 4. after a short hold the logo eases forward and the cover fades into
///    the first page (Welcome, or Home for a saved login, which loads
///    underneath meanwhile).
///
/// A tap skips it. With reduced motion the finished logo shows briefly and
/// the app appears without movement.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child, this.enabled = true});

  final Widget child;

  /// `false` shows [child] at once (tests).
  final bool enabled;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> with TickerProviderStateMixin {
  late bool _showing = widget.enabled;
  bool _started = false;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: AppAnimations.splashIntro,
  );
  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: AppAnimations.splashExit,
  );

  // Intro phases (fractions of splashIntro).
  late final Animation<double> _reveal = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.55, curve: Curves.easeInOutCubic),
  );
  late final Animation<double> _settle = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _rule = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.42, 0.78, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _tagline = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.55, 0.92, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _sheen = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.6, 1.0, curve: Curves.easeInOutSine),
  );

  // Exit.
  late final Animation<double> _exitFade = CurvedAnimation(
    parent: _exit,
    curve: const Interval(0.15, 1.0, curve: Curves.easeInCubic),
  );
  late final Animation<double> _exitZoom = CurvedAnimation(
    parent: _exit,
    curve: Curves.easeInCubic,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_showing || _started) return;
    _started = true;
    // Decode the logo before the first frame so the reveal starts at once.
    precacheImage(
      const AssetImage(AppImages.logoWordmark),
      context,
    ).catchError((_) {});
    _run(reduce: AppAnimations.reduceMotion(context));
  }

  Future<void> _run({required bool reduce}) async {
    try {
      if (reduce) {
        _intro.value = 1;
        await Future<void>.delayed(const Duration(milliseconds: 900));
      } else {
        await _intro.forward().orCancel;
        await Future<void>.delayed(AppAnimations.splashHold);
        if (!mounted || !_showing) return;
        await _exit.forward().orCancel;
      }
    } on TickerCanceled {
      return; // disposed or skipped
    }
    _finish();
  }

  void _finish() {
    if (mounted && _showing) setState(() => _showing = false);
  }

  void _skip() {
    _intro.stop();
    _exit.stop();
    _finish();
  }

  @override
  void dispose() {
    _intro.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_showing) return widget.child;
    final logoWidth = (MediaQuery.sizeOf(context).width * 0.62)
        .clamp(180.0, 300.0)
        .toDouble();
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: Semantics(
            label: 'Flaunze is starting',
            liveRegion: true,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: _skip,
              behavior: HitTestBehavior.opaque,
              child: AnimatedBuilder(
                animation: Listenable.merge([_intro, _exit]),
                builder: (context, _) => Opacity(
                  opacity: 1 - _exitFade.value,
                  child: ColoredBox(
                    color: AppColors.splashBackground,
                    child: Center(child: _content(logoWidth)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _content(double logoWidth) {
    final logoScale = 0.94 + 0.06 * _settle.value + 0.08 * _exitZoom.value;
    final logoHeight = logoWidth / AppLogo.aspectRatio;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.scale(
          scale: logoScale,
          child: _Sheen(
            progress: _sheen.value,
            child: _StitchReveal(
              progress: _reveal.value,
              child: Image.asset(
                AppImages.logoWordmark,
                width: logoWidth,
                height: logoHeight,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => SizedBox(height: logoHeight),
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        // Gold rule, drawn out from the centre.
        Opacity(
          opacity: (1 - _exitZoom.value * 1.6).clamp(0.0, 1.0),
          child: Container(
            width: 56 * _rule.value,
            height: 1.5,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(1),
              gradient: LinearGradient(
                colors: [
                  AppColors.secondaryFill.withValues(alpha: 0),
                  AppColors.secondaryFill,
                  AppColors.secondaryFill.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Opacity(
          opacity: (_tagline.value - _exitZoom.value * 1.6).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - _tagline.value)),
            child: Text(
              AppLogo.tagline.toUpperCase(),
              textAlign: TextAlign.center,
              style: AppText.body(
                size: 11,
                weight: FontWeight.w500,
                color: AppColors.textSecondary,
                letterSpacing: 2.6 + 1.0 * (1 - _tagline.value),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Shows [child] from the left edge up to [progress] (0 → 1), with a soft
/// feathered edge so the logo appears as if stitched in.
class _StitchReveal extends StatelessWidget {
  const _StitchReveal({required this.progress, required this.child});

  final double progress;
  final Widget child;

  static const double _feather = 0.22;

  @override
  Widget build(BuildContext context) {
    if (progress >= 1) return child;
    // Edge moves from just left of the logo to just past its right side.
    final edge = -_feather + progress * (1 + 2 * _feather);
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => LinearGradient(
        colors: const [Colors.white, Colors.transparent],
        stops: [
          (edge - _feather).clamp(0.0, 1.0),
          edge.clamp(0.0, 1.0),
        ],
      ).createShader(rect),
      child: child,
    );
  }
}

/// A faint diagonal light band that passes once over [child].
class _Sheen extends StatelessWidget {
  const _Sheen({required this.progress, required this.child});

  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (progress <= 0 || progress >= 1) return child;
    final centre = -0.3 + progress * 1.6;
    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (rect) => LinearGradient(
        begin: const Alignment(-1, -0.4),
        end: const Alignment(1, 0.4),
        colors: [
          Colors.white.withValues(alpha: 0),
          Colors.white.withValues(alpha: 0.55),
          Colors.white.withValues(alpha: 0),
        ],
        stops: [
          (centre - 0.12).clamp(0.0, 1.0),
          centre.clamp(0.0, 1.0),
          (centre + 0.12).clamp(0.0, 1.0),
        ],
      ).createShader(rect),
      child: child,
    );
  }
}
