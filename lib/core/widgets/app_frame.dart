import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Keeps the app at a phone-like reading width on tablets and in landscape:
/// the pages are designed for phones, so on a wide screen they are shown in
/// a centred column of [maxWidth] instead of being stretched edge to edge.
/// Pages, dialogs and sheets inside see the column's size as the screen.
class AppFrame extends StatelessWidget {
  const AppFrame({super.key, required this.child});

  static const double maxWidth = 600;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.size.width <= maxWidth) return child;
    EdgeInsets inner(EdgeInsets p) => p.copyWith(left: 0, right: 0);
    return ColoredBox(
      color: AppColors.surfaceVariant,
      child: Center(
        child: SizedBox(
          width: maxWidth,
          child: MediaQuery(
            data: mq.copyWith(
              size: Size(maxWidth, mq.size.height),
              padding: inner(mq.padding),
              viewPadding: inner(mq.viewPadding),
            ),
            child: ClipRect(child: child),
          ),
        ),
      ),
    );
  }
}
