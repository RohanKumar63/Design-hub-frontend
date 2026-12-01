import 'package:flutter/material.dart';

/// Root frame wrapper for the app.
///
/// Lets every screen render full-bleed across phones and tablets so each page
/// handles its own responsive constraints without letterboxing.
class AppFrame extends StatelessWidget {
  const AppFrame({super.key, required this.child});

  static const double maxWidth = 600;

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
