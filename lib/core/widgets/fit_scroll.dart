import 'package:flutter/material.dart';

/// Lays [child] out to fill the available height. It only scrolls when the
/// content is taller than the screen (very small devices / large text).
class FitScroll extends StatelessWidget {
  const FitScroll({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: constraints.maxHeight - padding.vertical,
          ),
          child: child,
        ),
      ),
    );
  }
}
