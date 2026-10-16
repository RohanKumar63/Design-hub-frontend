import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/theme/app_colors.dart';

/// WCAG 2 contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('role palette meets WCAG AA', () {
    // Text roles must pass 4.5:1 on the backgrounds they are used on.
    const lightBackgrounds = {
      'background': AppColors.background,
      'surface': AppColors.surface,
      'card': AppColors.card,
    };
    const tints = {
      'surfaceVariant': AppColors.surfaceVariant,
      'primaryLight': AppColors.primaryLight,
      'successBg': AppColors.successBg,
      'warningBg': AppColors.warningBg,
      'errorBg': AppColors.errorBg,
      'infoBg': AppColors.infoBg,
      'accentBg': AppColors.accentBg,
    };

    // Neutral and brand text goes on any light background or tint.
    const textEverywhere = {
      'primary': AppColors.primary,
      'textPrimary': AppColors.textPrimary,
      'textBody': AppColors.textBody,
      'textSecondary': AppColors.textSecondary,
      'secondary': AppColors.secondary,
    };
    for (final MapEntry(key: fg, value: f) in textEverywhere.entries) {
      for (final MapEntry(key: bg, value: b) in {
        ...lightBackgrounds,
        ...tints,
      }.entries) {
        test('$fg on $bg', () {
          expect(contrast(f, b), greaterThanOrEqualTo(4.5));
        });
      }
    }

    // Status text goes on light backgrounds and on its own tint.
    const statusText = {
      'success': (AppColors.success, AppColors.successBg),
      'warningText': (AppColors.warningText, AppColors.warningBg),
      'error': (AppColors.error, AppColors.errorBg),
      'info': (AppColors.info, AppColors.infoBg),
      'accentText': (AppColors.accentText, AppColors.accentBg),
    };
    for (final MapEntry(key: fg, value: (f, tint)) in statusText.entries) {
      for (final MapEntry(key: bg, value: b) in {
        ...lightBackgrounds,
        'own tint': tint,
      }.entries) {
        test('$fg on $bg', () {
          expect(contrast(f, b), greaterThanOrEqualTo(4.5));
        });
      }
    }

    // Icon colours need 3:1 (WCAG 1.4.11).
    const icons = {
      'warning': (AppColors.warning, AppColors.warningBg),
      'accent': (AppColors.accent, AppColors.accentBg),
    };
    for (final MapEntry(key: fg, value: (f, tint)) in icons.entries) {
      for (final MapEntry(key: bg, value: b) in {
        ...lightBackgrounds,
        'own tint': tint,
      }.entries) {
        test('$fg icons on $bg', () {
          expect(contrast(f, b), greaterThanOrEqualTo(3));
        });
      }
    }

    for (final MapEntry(key: bg, value: b) in lightBackgrounds.entries) {
      test('textHint on $bg', () {
        expect(contrast(AppColors.textHint, b), greaterThanOrEqualTo(4.5));
      });
    }

    test('onPrimary on primary and primaryDark', () {
      expect(
        contrast(AppColors.onPrimary, AppColors.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(AppColors.onPrimary, AppColors.primaryDark),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(AppColors.secondaryLight, AppColors.primary),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('onSecondary on secondary', () {
      expect(
        contrast(AppColors.onSecondary, AppColors.secondary),
        greaterThanOrEqualTo(4.5),
      );
    });
  });
}
