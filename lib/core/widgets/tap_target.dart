import 'package:flutter/widgets.dart';

/// Minimum touch area for anything tappable (Android and WCAG: 48×48).
const double kMinTapTarget = 48;

/// Gives a small control a touch area of at least [kMinTapTarget] without
/// changing how it looks: [child] keeps its size, centred in the larger
/// area, and a tap anywhere in that area counts.
class TapTarget extends StatelessWidget {
  const TapTarget({
    super.key,
    required this.child,
    required this.onTap,
    this.minWidth = kMinTapTarget,
    this.minHeight = kMinTapTarget,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double minWidth;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: MinTapArea(minWidth: minWidth, minHeight: minHeight, child: child),
    );
  }
}

/// The sizing half of [TapTarget], for controls that already handle the
/// tap themselves (put it inside their `GestureDetector` / `InkWell`).
class MinTapArea extends StatelessWidget {
  const MinTapArea({
    super.key,
    required this.child,
    this.minWidth = kMinTapTarget,
    this.minHeight = kMinTapTarget,
  });

  final Widget child;
  final double minWidth;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: minWidth, minHeight: minHeight),
      child: Center(widthFactor: 1, heightFactor: 1, child: child),
    );
  }
}
