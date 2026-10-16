import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/app/theme/app_colors.dart';
import 'package:design_hub/app/theme/app_theme.dart';

/// The theme takes every colour from the role tokens, and a field that draws
/// its own box (`border: InputBorder.none`) gets no extra outline from it.
void main() {
  final theme = buildAppTheme();

  test('colour scheme uses the role tokens', () {
    final s = theme.colorScheme;
    expect(s.primary, AppColors.primary);
    expect(s.onPrimary, AppColors.onPrimary);
    expect(s.primaryContainer, AppColors.primaryLight);
    expect(s.secondary, AppColors.secondary);
    expect(s.error, AppColors.error);
    expect(s.errorContainer, AppColors.errorBg);
    expect(s.surface, AppColors.surface);
    expect(s.onSurface, AppColors.textPrimary);
    expect(s.onSurfaceVariant, AppColors.textSecondary);
    expect(s.outline, AppColors.borderStrong);
    expect(s.outlineVariant, AppColors.border);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
  });

  test('components resolve to the role tokens', () {
    expect(
      theme.filledButtonTheme.style!.backgroundColor!.resolve({}),
      AppColors.primary,
    );
    expect(
      theme.outlinedButtonTheme.style!.foregroundColor!.resolve({}),
      AppColors.primary,
    );
    expect(
      theme.textButtonTheme.style!.foregroundColor!.resolve({}),
      AppColors.primary,
    );
    expect(
      theme.switchTheme.trackColor!.resolve({WidgetState.selected}),
      AppColors.primary,
    );
    expect(
      theme.checkboxTheme.fillColor!.resolve({WidgetState.selected}),
      AppColors.primary,
    );
    expect(theme.progressIndicatorTheme.color, AppColors.primary);
    expect(theme.snackBarTheme.backgroundColor, AppColors.primaryDark);
    expect(theme.dialogTheme.backgroundColor, AppColors.surface);
    expect(theme.cardTheme.color, AppColors.card);
    expect(theme.dividerTheme.color, AppColors.divider);
    expect(theme.tabBarTheme.labelColor, AppColors.primary);
    expect(theme.inputDecorationTheme.hintStyle!.color, AppColors.textHint);
  });

  testWidgets('a borderless field gets no outline when focused', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: TextField(
            focusNode: focus,
            decoration: const InputDecoration(border: InputBorder.none),
          ),
        ),
      ),
    );
    focus.requestFocus();
    await tester.pumpAndSettle();
    final decorator = tester.widget<InputDecorator>(
      find.byType(InputDecorator),
    );
    final d = decorator.decoration.applyDefaults(theme.inputDecorationTheme);
    expect(d.focusedBorder, isNull);
    expect(d.enabledBorder, isNull);
    expect(d.border, InputBorder.none);
  });

  testWidgets('a plain field gets the themed outline in brand colours', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(body: TextField()),
      ),
    );
    final decorator = tester.widget<InputDecorator>(
      find.byType(InputDecorator),
    );
    final d = decorator.decoration.applyDefaults(theme.inputDecorationTheme);
    expect(d.border, isA<OutlineInputBorder>());
  });
}
