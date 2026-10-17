import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../app/theme/app_animations.dart';

/// Whether the bottom bar and the page header are on screen. One per shell
/// (user, designer); scrolling the page changes it.
class ChromeVisibility extends ValueNotifier<bool> {
  ChromeVisibility() : super(true);

  void show() => value = true;
  void hide() => value = false;
}

/// Watches vertical scrolling below it and hides [visibility] while the user
/// scrolls down, showing it again on any small scroll up or at the top.
/// Horizontal rows (reels strip, chips) and overscroll bounce are ignored.
///
/// Put it once around a shell's body; descendants read the same value
/// through [HideOnScrollHeader].
class HideOnScroll extends StatefulWidget {
  const HideOnScroll({
    super.key,
    required this.visibility,
    required this.child,
    this.enabled = true,
  });

  final ChromeVisibility visibility;
  final Widget child;

  /// `false` keeps everything shown and ignores scrolling (e.g. Reels).
  final bool enabled;

  @override
  State<HideOnScroll> createState() => _HideOnScrollState();
}

class _HideOnScrollState extends State<HideOnScroll> {
  /// Distance scrolled in the current direction (down > 0, up < 0).
  double _travel = 0;

  @override
  void didUpdateWidget(HideOnScroll old) {
    super.didUpdateWidget(old);
    if (!widget.enabled) {
      _travel = 0;
      widget.visibility.show();
    }
  }

  bool _onScroll(ScrollNotification n) {
    if (!widget.enabled || n.metrics.axis != Axis.vertical) return false;
    final m = n.metrics;
    if (n is ScrollUpdateNotification) {
      // Back at the top: always show.
      if (m.pixels <= m.minScrollExtent + 1) {
        _travel = 0;
        widget.visibility.show();
        return false;
      }
      // Bounce past either end is not the user changing direction.
      if (m.outOfRange) return false;
      final delta = n.scrollDelta ?? 0;
      if (delta == 0) return false;
      if ((delta > 0) != (_travel > 0)) _travel = 0;
      _travel += delta;
      if (_travel > AppAnimations.hideAfterScroll) {
        widget.visibility.hide();
      } else if (_travel < -AppAnimations.showAfterScroll) {
        widget.visibility.show();
      }
    } else if (n is UserScrollNotification &&
        n.direction == ScrollDirection.idle &&
        m.pixels <= m.minScrollExtent + 1) {
      widget.visibility.show();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return _ChromeScope(
      visibility: widget.visibility,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: widget.child,
      ),
    );
  }
}

class _ChromeScope extends InheritedWidget {
  const _ChromeScope({required this.visibility, required super.child});

  final ChromeVisibility visibility;

  @override
  bool updateShouldNotify(_ChromeScope old) => visibility != old.visibility;
}

/// The shell's bottom bar: slides down out of view while [visibility] is
/// hidden. Only this widget rebuilds when it changes, never the page.
class HideOnScrollBar extends StatelessWidget {
  const HideOnScrollBar({
    super.key,
    required this.visibility,
    required this.child,
  });

  final ChromeVisibility visibility;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: visibility,
      child: child,
      builder: (context, shown, bar) => AnimatedSlide(
        // A little past its own height so the shadow goes too.
        offset: shown ? Offset.zero : const Offset(0, 1.3),
        duration: AppAnimations.of(context, AppAnimations.chromeHide),
        curve: AppAnimations.chromeCurve,
        child: ExcludeSemantics(
          excluding: !shown,
          child: IgnorePointer(ignoring: !shown, child: bar),
        ),
      ),
    );
  }
}

/// A page's fixed header (logo, search, top bar) that folds away with the
/// bottom bar and comes back with it — like a floating, snapping app bar.
/// Outside a [HideOnScroll] it is just [child].
class HideOnScrollHeader extends StatelessWidget {
  const HideOnScrollHeader({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_ChromeScope>();
    if (scope == null) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: scope.visibility,
      child: child,
      builder: (context, shown, header) {
        final duration = AppAnimations.of(context, AppAnimations.chromeHide);
        return ClipRect(
          child: AnimatedAlign(
            alignment: Alignment.bottomCenter,
            heightFactor: shown ? 1 : 0,
            duration: duration,
            curve: AppAnimations.chromeCurve,
            child: AnimatedOpacity(
              opacity: shown ? 1 : 0,
              duration: duration,
              curve: AppAnimations.chromeCurve,
              child: ExcludeSemantics(
                excluding: !shown,
                child: IgnorePointer(ignoring: !shown, child: header),
              ),
            ),
          ),
        );
      },
    );
  }
}
