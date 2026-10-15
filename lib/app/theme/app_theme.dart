import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

/// App-wide Material theme. Screens draw most of their own UI, so this is
/// mainly for Material pieces they reuse: dialogs, snackbars, bottom sheets,
/// switches, progress indicators, text buttons and plain text fields. It
/// uses the brand colours instead of a generated seed palette.
ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.forest,
    onPrimary: Colors.white,
    secondary: AppColors.goldText,
    onSecondary: Colors.white,
    error: AppColors.danger,
    onError: Colors.white,
    surface: AppColors.cream,
    onSurface: AppColors.ink,
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Montserrat',
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.cream,
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.forest,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.forest,
      contentTextStyle: AppText.body(size: 13, color: Colors.white),
      actionTextColor: AppColors.goldLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.cream,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: AppText.heading(
        size: 20,
        weight: FontWeight.w600,
        color: AppColors.forest,
      ),
      contentTextStyle: AppText.body(size: 14, color: AppColors.ink),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.cream,
      surfaceTintColor: Colors.transparent,
      showDragHandle: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.white : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.forest : null,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.forest,
        minimumSize: const Size(48, 48),
        textStyle: AppText.body(
          size: 14,
          weight: FontWeight.w600,
          color: AppColors.forest,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      hintStyle: AppText.body(size: 14, color: AppColors.mutedGrey),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.forest, width: 1.5),
      ),
    ),
  );
}
