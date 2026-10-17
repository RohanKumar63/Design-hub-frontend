import 'package:flutter/widgets.dart';

/// How much the phone's text-size setting enlarges text (1.0 = default,
/// 1.3 / 1.5 for "large" sizes). Fixed-height rows that hold text (a
/// carousel, a tile caption) multiply their text part by it, so larger
/// system text makes them taller instead of clipping.
double textGrowth(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(100) / 100;
