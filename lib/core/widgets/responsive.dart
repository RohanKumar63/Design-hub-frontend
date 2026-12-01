import 'package:flutter/material.dart';

/// Shared breakpoints and layout helpers for tablet responsiveness.
///
/// Screens at phone widths (`<= tabletBreakpoint`) render identically to their
/// original mobile layouts; wider screens expand edge-to-edge backgrounds and
/// cap content or add grid columns where appropriate.
abstract final class Responsive {
  /// Width threshold above which tablet layouts are applied.
  static const double tabletBreakpoint = 600;

  /// Whether the current window is wider than a phone portrait screen.
  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width > tabletBreakpoint;

  /// Responsive grid column count for a given available [width].
  static int gridColumns(
    double width, {
    int mobile = 2,
    int tablet = 3,
    int largeTablet = 4,
  }) {
    if (width > 900) return largeTablet;
    if (width > tabletBreakpoint) return tablet;
    return mobile;
  }
}

/// Centers [child] within [maxWidth] on tablet widths while returning [child]
/// unchanged on phone widths (`<= Responsive.tabletBreakpoint`).
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = 720,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    if (!Responsive.isTablet(context)) return child;
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
