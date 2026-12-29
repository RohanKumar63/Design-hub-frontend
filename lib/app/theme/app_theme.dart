import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

/// The app's colour scheme, built only from the role tokens in [AppColors].
const ColorScheme appColorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: AppColors.primary,
  onPrimary: AppColors.onPrimary,
  primaryContainer: AppColors.primaryLight,
  onPrimaryContainer: AppColors.primaryDark,
  secondary: AppColors.secondary,
  onSecondary: AppColors.onSecondary,
  secondaryContainer: AppColors.secondaryLight,
  onSecondaryContainer: AppColors.primaryDark,
  tertiary: AppColors.accentText,
  onTertiary: AppColors.onPrimary,
  tertiaryContainer: AppColors.accentBg,
  onTertiaryContainer: AppColors.accentText,
  error: AppColors.error,
  onError: AppColors.onPrimary,
  errorContainer: AppColors.errorBg,
  onErrorContainer: AppColors.error,
  surface: AppColors.surface,
  onSurface: AppColors.textPrimary,
  onSurfaceVariant: AppColors.textSecondary,
  surfaceDim: AppColors.surfaceVariant,
  surfaceBright: AppColors.surface,
  surfaceContainerLowest: AppColors.surface,
  surfaceContainerLow: AppColors.background,
  surfaceContainer: AppColors.background,
  surfaceContainerHigh: AppColors.surfaceVariant,
  surfaceContainerHighest: AppColors.surfaceVariant,
  outline: AppColors.borderStrong,
  outlineVariant: AppColors.border,
  shadow: AppColors.primaryDark,
  scrim: AppColors.primaryDark,
  inverseSurface: AppColors.primaryDark,
  onInverseSurface: AppColors.onPrimary,
  inversePrimary: AppColors.secondaryLight,
  surfaceTint: Colors.transparent,
);

/// App-wide Material theme. Screens draw much of their own UI; this gives
/// every Material widget they use (or will use) the brand colours instead of
/// Material's generated purple defaults. Light only: the app has no dark
/// mode.
ThemeData buildAppTheme() {
  const scheme = appColorScheme;
  // Pill buttons, like the app's main [AppButton].
  const buttonShape = StadiumBorder();
  // Colour is replaced by each button's foregroundColor.
  final buttonText = AppText.body(
    size: 14,
    weight: FontWeight.w600,
    color: AppColors.primary,
  );
  const minButton = Size(48, 48);
  const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 12);

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Montserrat',
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    canvasColor: AppColors.background,
    dividerColor: AppColors.divider,
    disabledColor: AppColors.textDisabled,
    hintColor: AppColors.textHint,
    splashColor: AppColors.primary.withValues(alpha: 0.08),
    highlightColor: AppColors.primary.withValues(alpha: 0.04),
    iconTheme: const IconThemeData(color: AppColors.textPrimary),

    // ── Bars ────────────────────────────────────────────────────────────
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      iconTheme: const IconThemeData(color: AppColors.textPrimary),
      titleTextStyle: AppText.heading(
        size: 20,
        weight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.primaryLight,
      shadowColor: AppColors.shadow,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.textSecondary,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => AppText.body(
          size: 11,
          weight: s.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w500,
          color: s.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.textSecondary,
        ),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textSecondary,
      elevation: 0,
      type: BottomNavigationBarType.fixed,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.primary,
      unselectedLabelColor: AppColors.textSecondary,
      indicatorColor: AppColors.primary,
      dividerColor: AppColors.divider,
      labelStyle: AppText.body(
        size: 14,
        weight: FontWeight.w600,
        color: AppColors.primary,
      ),
      unselectedLabelStyle: AppText.body(
        size: 14,
        weight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
    ),

    // ── Buttons ─────────────────────────────────────────────────────────
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        disabledBackgroundColor: AppColors.border,
        disabledForegroundColor: AppColors.textDisabled,
        minimumSize: minButton,
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        disabledBackgroundColor: AppColors.border,
        disabledForegroundColor: AppColors.textDisabled,
        elevation: 0,
        minimumSize: minButton,
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? AppColors.textDisabled
              : AppColors.primary,
        ),
        side: WidgetStateProperty.resolveWith(
          (s) => BorderSide(
            color: s.contains(WidgetState.disabled)
                ? AppColors.border
                : AppColors.borderStrong,
          ),
        ),
        minimumSize: const WidgetStatePropertyAll(minButton),
        padding: const WidgetStatePropertyAll(buttonPadding),
        shape: const WidgetStatePropertyAll(buttonShape),
        textStyle: WidgetStatePropertyAll(buttonText),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        disabledForegroundColor: AppColors.textDisabled,
        minimumSize: minButton,
        textStyle: buttonText,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        disabledForegroundColor: AppColors.textDisabled,
        minimumSize: minButton,
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.onPrimary,
      elevation: 2,
      shape: StadiumBorder(),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.surface,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.onPrimary
              : AppColors.textPrimary,
        ),
        iconColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.onPrimary
              : AppColors.textSecondary,
        ),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.border)),
        textStyle: WidgetStatePropertyAll(
          AppText.body(
            size: 13,
            weight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        minimumSize: const WidgetStatePropertyAll(Size(48, 44)),
      ),
    ),

    // ── Inputs ──────────────────────────────────────────────────────────
    // Only `border` is set, never enabledBorder / focusedBorder: Flutter
    // copies those theme borders onto every field that does not set its
    // own, which would draw a second outline inside fields that use
    // `border: InputBorder.none` inside their own box. With `border` alone,
    // focus and error colours come from the scheme (primary / error).
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      hintStyle: AppText.body(size: 14, color: AppColors.textHint),
      labelStyle: AppText.body(size: 14, color: AppColors.textSecondary),
      floatingLabelStyle: AppText.body(size: 14, color: AppColors.primary),
      helperStyle: AppText.body(size: 12, color: AppColors.textSecondary),
      errorStyle: AppText.body(size: 12, color: AppColors.error),
      prefixIconColor: AppColors.textSecondary,
      suffixIconColor: AppColors.textSecondary,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppColors.primary,
      selectionColor: AppColors.primary.withValues(alpha: 0.2),
      selectionHandleColor: AppColors.primary,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? (s.contains(WidgetState.disabled)
                  ? AppColors.textDisabled
                  : AppColors.primary)
            : Colors.transparent,
      ),
      checkColor: const WidgetStatePropertyAll(AppColors.onPrimary),
      side: WidgetStateBorderSide.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? BorderSide.none
            : const BorderSide(color: AppColors.borderStrong, width: 1.5),
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.borderStrong,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.onPrimary
            : AppColors.surface,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.borderStrong,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.primary,
      inactiveTrackColor: AppColors.border,
      thumbColor: AppColors.primary,
      overlayColor: AppColors.primary.withValues(alpha: 0.12),
      valueIndicatorColor: AppColors.primaryDark,
      valueIndicatorTextStyle: AppText.body(
        size: 12,
        weight: FontWeight.w600,
        color: AppColors.onPrimary,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      disabledColor: AppColors.surfaceVariant,
      checkmarkColor: AppColors.onPrimary,
      deleteIconColor: AppColors.textSecondary,
      side: const BorderSide(color: AppColors.border),
      shape: const StadiumBorder(),
      // RawChip only resolves `WidgetStateColor` on `labelStyle.color`
      // (a `WidgetStateTextStyle` resolves to an empty `TextStyle` with null
      // color). Selected chips sit on dark green, unselected on surface.
      labelStyle: AppText.body(
        size: 13,
        weight: FontWeight.w500,
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onPrimary
              : AppColors.textPrimary,
        ),
      ),
      secondaryLabelStyle: AppText.body(
        size: 13,
        weight: FontWeight.w600,
        color: AppColors.onPrimary,
      ),
    ),

    // ── Containers ──────────────────────────────────────────────────────
    // Raised by a soft shadow, no outline (see AppDecor.card for boxes
    // drawn by hand).
    cardTheme: CardThemeData(
      color: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shadowColor: AppColors.cardShadow,
      elevation: 3,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: AppColors.primary,
      textColor: AppColors.textPrimary,
      selectedColor: AppColors.primary,
      selectedTileColor: AppColors.primaryLight,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      minVerticalPadding: 12,
      horizontalTitleGap: 14,
      titleTextStyle: AppText.body(
        size: 15,
        weight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
      subtitleTextStyle: AppText.body(
        size: 12.5,
        color: AppColors.textSecondary,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.divider,
      thickness: 1,
      space: 1,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      barrierColor: AppColors.scrim,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: AppText.heading(
        size: 20,
        weight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
      contentTextStyle: AppText.body(size: 14, color: AppColors.textBody),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: AppColors.scrim,
      dragHandleColor: AppColors.borderStrong,
      showDragHandle: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      textStyle: AppText.body(size: 14, color: AppColors.textPrimary),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.primaryDark,
      contentTextStyle: AppText.body(size: 13, color: AppColors.onPrimary),
      actionTextColor: AppColors.secondaryLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: AppText.body(size: 12, color: AppColors.onPrimary),
    ),
    badgeTheme: BadgeThemeData(
      backgroundColor: AppColors.error,
      textColor: AppColors.onPrimary,
      textStyle: AppText.body(
        size: 10,
        weight: FontWeight.w600,
        color: AppColors.onPrimary,
      ),
    ),

    // ── Progress ────────────────────────────────────────────────────────
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: AppColors.primaryLight,
      circularTrackColor: Colors.transparent,
      refreshBackgroundColor: AppColors.surface,
    ),

    // ── Pickers ─────────────────────────────────────────────────────────
    datePickerTheme: DatePickerThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: AppColors.primary,
      headerForegroundColor: AppColors.onPrimary,
      dividerColor: AppColors.divider,
      todayForegroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.onPrimary
            : AppColors.primary,
      ),
      todayBorder: const BorderSide(color: AppColors.primary),
      dayForegroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.onPrimary
            : s.contains(WidgetState.disabled)
            ? AppColors.textDisabled
            : AppColors.textPrimary,
      ),
      dayBackgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.primary : null,
      ),
      yearForegroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.onPrimary
            : AppColors.textPrimary,
      ),
      yearBackgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.primary : null,
      ),
      cancelButtonStyle: TextButton.styleFrom(
        foregroundColor: AppColors.textSecondary,
      ),
      confirmButtonStyle: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
      ),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: AppColors.surface,
      dialBackgroundColor: AppColors.surfaceVariant,
      dialHandColor: AppColors.primary,
      dialTextColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.onPrimary
            : AppColors.textPrimary,
      ),
      hourMinuteColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.primaryLight
            : AppColors.surfaceVariant,
      ),
      hourMinuteTextColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.textPrimary,
      ),
      dayPeriodColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.primaryLight
            : Colors.transparent,
      ),
      dayPeriodTextColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.textSecondary,
      ),
      dayPeriodBorderSide: const BorderSide(color: AppColors.border),
      entryModeIconColor: AppColors.textSecondary,
      cancelButtonStyle: TextButton.styleFrom(
        foregroundColor: AppColors.textSecondary,
      ),
      confirmButtonStyle: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
      ),
    ),
  );
}
