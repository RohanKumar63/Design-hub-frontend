import 'package:flutter/material.dart';

import '../../app/theme/app_animations.dart';
import '../../app/theme/app_colors.dart';
import '../constants/app_images.dart';

/// Opening animation over the app: the Flaunze logo GIF plays once on the
/// launch-screen colour, holds, then fades to show the first page (Welcome,
/// or Home for a saved login, which loads underneath meanwhile). A tap
/// skips it. With reduced motion the logo shows briefly without the fade.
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

  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: AppAnimations.splashHold,
  );
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: AppAnimations.splashFade,
    value: 1,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_showing || _started) return;
    _started = true;
    // Decode the GIF before the first frame so it starts at once.
    precacheImage(
      const AssetImage(AppImages.splashAnimation),
      context,
    ).catchError((_) {});
    _run(reduce: AppAnimations.reduceMotion(context));
  }

  Future<void> _run({required bool reduce}) async {
    try {
      if (reduce) _hold.duration = const Duration(milliseconds: 900);
      await _hold.forward().orCancel;
      if (!reduce) await _fade.reverse().orCancel;
    } on TickerCanceled {
      return; // disposed or skipped
    }
    _finish();
  }

  void _finish() {
    if (mounted && _showing) setState(() => _showing = false);
  }

  void _skip() {
    _hold.stop();
    _fade.stop();
    _finish();
  }

  @override
  void dispose() {
    _hold.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_showing) return widget.child;
    final width = MediaQuery.sizeOf(context).width;
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: FadeTransition(
            opacity: _fade,
            child: Semantics(
              label: 'Flaunze is starting',
              liveRegion: true,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: _skip,
                behavior: HitTestBehavior.opaque,
                child: ColoredBox(
                  color: AppColors.splashBackground,
                  child: Center(
                    child: Image.asset(
                      AppImages.splashAnimation,
                      // The GIF is 540 × 960 with the logo across the
                      // middle; as wide as the phone, at most its own size.
                      width: width.clamp(0, 540).toDouble(),
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
