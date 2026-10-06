import 'package:flutter/material.dart';

/// Typography. Only two families are used across the app:
/// - Playfair Display: logo and main headings
/// - Montserrat: buttons, navigation and body text
abstract final class AppText {
  static const String _heading = 'PlayfairDisplay';
  static const String _body = 'Montserrat';

  static TextStyle heading({
    required double size,
    required Color color,
    FontWeight weight = FontWeight.w400,
    double? height,
  }) => TextStyle(
    fontFamily: _heading,
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
    color: color,
    height: height,
  );

  static TextStyle body({
    required double size,
    required Color color,
    FontWeight weight = FontWeight.w400,
    double? height,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: _body,
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}
