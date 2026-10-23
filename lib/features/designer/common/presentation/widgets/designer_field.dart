import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';

/// Visual settings for [DesignerField]. The designer screens use three slightly
/// different input looks in Figma, so each has a preset.
class DesignerFieldStyle {
  const DesignerFieldStyle({
    required this.height,
    required this.radius,
    required this.borderColor,
    required this.iconSize,
    required this.iconColor,
    required this.horizontalPadding,
    required this.iconGap,
    required this.labelStyle,
    required this.textStyle,
    required this.hintStyle,
    this.fillColor = AppColors.surface,
    this.labelGap = 6,
    this.asteriskColor = AppColors.error,
  });

  final double height;
  final double radius;
  final Color borderColor;
  final double iconSize;
  final Color iconColor;
  final double horizontalPadding;
  final double iconGap;
  final TextStyle labelStyle;
  final TextStyle textStyle;
  final TextStyle hintStyle;
  final Color fillColor;
  final double labelGap;
  final Color asteriskColor;

  /// Designer sign-up (Figma 55:1241).
  static final DesignerFieldStyle signup = DesignerFieldStyle(
    height: 44,
    radius: 8,
    borderColor: AppColors.border,
    iconSize: 16,
    iconColor: AppColors.textSecondary,
    horizontalPadding: 14,
    iconGap: 10,
    labelStyle: AppText.body(
      size: 12,
      weight: FontWeight.w700,
      color: AppColors.primaryDark,
    ),
    textStyle: AppText.body(
      size: 13,
      weight: FontWeight.w500,
      color: AppColors.primaryDark,
    ),
    hintStyle: AppText.body(
      size: 13,
      weight: FontWeight.w500,
      color: AppColors.textSecondary,
    ),
  );

  /// Designer edit profile (Figma 124:5).
  static final DesignerFieldStyle editProfile = DesignerFieldStyle(
    height: 46,
    radius: 8,
    borderColor: AppColors.border,
    iconSize: 18,
    iconColor: AppColors.textPrimary,
    horizontalPadding: 16,
    iconGap: 10,
    asteriskColor: AppColors.error,
    labelStyle: AppText.body(
      size: 13,
      weight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
    textStyle: AppText.body(
      size: 14,
      weight: FontWeight.w500,
      color: AppColors.textPrimary,
    ),
    hintStyle: AppText.body(
      size: 14,
      weight: FontWeight.w500,
      color: AppColors.textSecondary,
    ),
  );

  /// Designer change password (Figma 124:891).
  static final DesignerFieldStyle password = DesignerFieldStyle(
    height: 48,
    radius: 10,
    borderColor: AppColors.border,
    iconSize: 18,
    iconColor: AppColors.textSecondary,
    horizontalPadding: 16,
    iconGap: 12,
    labelGap: 8,
    asteriskColor: AppColors.error,
    labelStyle: AppText.body(
      size: 14,
      weight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
    textStyle: AppText.body(size: 14, color: AppColors.textPrimary),
    hintStyle: AppText.body(size: 14, color: AppColors.textSecondary),
  );

  /// Store setup, step 1 (Figma 55:1696).
  static final DesignerFieldStyle storeBasic = DesignerFieldStyle(
    height: 48,
    radius: 10,
    borderColor: AppColors.border,
    iconSize: 20,
    iconColor: AppColors.textPrimary,
    horizontalPadding: 16,
    iconGap: 12,
    fillColor: Colors.transparent,
    labelGap: 8,
    labelStyle: AppText.body(
      size: 13,
      weight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
    textStyle: AppText.body(size: 13, color: AppColors.textPrimary),
    hintStyle: AppText.body(size: 13, color: AppColors.textHint),
  );

  /// Add / Edit Service (Figma 125:811).
  static final DesignerFieldStyle serviceForm = DesignerFieldStyle(
    height: 48,
    radius: 12,
    borderColor: AppColors.border,
    iconSize: 18,
    iconColor: AppColors.textSecondary,
    horizontalPadding: 16,
    iconGap: 10,
    labelGap: 8,
    asteriskColor: AppColors.error,
    labelStyle: AppText.body(
      size: 14,
      weight: FontWeight.w700,
      color: AppColors.textPrimary,
    ),
    textStyle: AppText.body(size: 14, color: AppColors.textPrimary),
    hintStyle: AppText.body(size: 14, color: AppColors.textSecondary),
  );

  /// Edit Portfolio Image (Figma 108:4).
  static final DesignerFieldStyle portfolioForm = DesignerFieldStyle(
    height: 44,
    radius: 10,
    borderColor: AppColors.border,
    iconSize: 16,
    iconColor: AppColors.textPrimary,
    horizontalPadding: 14,
    iconGap: 8,
    labelGap: 6,
    asteriskColor: AppColors.error,
    labelStyle: AppText.body(
      size: 13,
      weight: FontWeight.w700,
      color: AppColors.textPrimary,
    ),
    textStyle: AppText.body(size: 13, color: AppColors.textPrimary),
    hintStyle: AppText.body(size: 13, color: AppColors.textSecondary),
  );

  /// Store setup, step 2 (Figma 55:1824).
  static final DesignerFieldStyle services = DesignerFieldStyle(
    height: 44,
    radius: 8,
    borderColor: AppColors.border,
    iconSize: 18,
    iconColor: AppColors.primary,
    horizontalPadding: 12,
    iconGap: 8,
    asteriskColor: AppColors.error,
    labelStyle: AppText.body(
      size: 13,
      weight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
    textStyle: AppText.body(size: 14, color: AppColors.textPrimary),
    hintStyle: AppText.body(size: 14, color: AppColors.textSecondary),
  );
}

/// Label above a bordered input with a leading icon. Also covers read-only
/// "picker" fields (tap to choose from a list) via [onTap] + [showChevron].
class DesignerField extends StatelessWidget {
  const DesignerField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.style,
    this.iconAsset,
    this.leadingText,
    this.trailingText,
    this.isRequired = false,
    this.isOptional = false,
    this.obscure = false,
    this.onToggleObscure,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.showChevron = false,
    this.maxLength,
    this.inputFormatters,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final DesignerFieldStyle style;
  final String? iconAsset;

  /// Text shown instead of an icon, e.g. the rupee sign.
  final String? leadingText;

  /// Unit shown after the typed text, e.g. "Days".
  final String? trailingText;

  /// Adds a red asterisk after the label.
  final bool isRequired;

  /// Adds "(Optional)" after the label.
  final bool isOptional;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// When set the field is read-only and tapping opens a picker.
  final VoidCallback? onTap;
  final bool showChevron;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    final isPicker = onTap != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(
          label,
          style: style.labelStyle,
          isRequired: isRequired,
          isOptional: isOptional,
          asteriskColor: style.asteriskColor,
        ),
        SizedBox(height: style.labelGap),
        // A picker opens a list: screen readers hear its name and choice.
        Semantics(
          button: isPicker,
          label: isPicker
              ? '$label, ${controller.text.isEmpty ? hint : controller.text}'
              : null,
          excludeSemantics: isPicker,
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: Container(
              // At least 48 px (touch target); grows with large system text.
              constraints: BoxConstraints(
                minHeight: style.height < 48 ? 48 : style.height,
              ),
              padding: EdgeInsets.symmetric(
                horizontal: style.horizontalPadding,
              ),
              decoration: BoxDecoration(
                color: style.fillColor,
                borderRadius: BorderRadius.circular(style.radius),
                border: Border.all(
                  color: hasError ? AppColors.error : style.borderColor,
                ),
              ),
              child: Row(
                children: [
                  if (iconAsset != null) ...[
                    AppIcon(
                      iconAsset!,
                      size: style.iconSize,
                      color: style.iconColor,
                    ),
                    SizedBox(width: style.iconGap),
                  ] else if (leadingText != null) ...[
                    Text(
                      leadingText!,
                      style: style.textStyle.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: style.iconGap),
                  ],
                  Expanded(
                    child: IgnorePointer(
                      ignoring: isPicker,
                      child: TextField(
                        controller: controller,
                        readOnly: isPicker,
                        obscureText: obscure,
                        keyboardType: keyboardType,
                        textInputAction: textInputAction,
                        autofillHints: autofillHints,
                        maxLength: maxLength,
                        inputFormatters: inputFormatters,
                        onChanged: onChanged,
                        onSubmitted: onSubmitted,
                        style: style.textStyle,
                        decoration: InputDecoration(
                          isDense: true,
                          // The input fills the box, so it is the tap target.
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 15,
                          ),
                          counterText: '',
                          border: InputBorder.none,
                          hintText: hint,
                          hintStyle: style.hintStyle,
                        ),
                      ),
                    ),
                  ),
                  if (trailingText != null) ...[
                    SizedBox(width: style.iconGap),
                    Text(
                      trailingText!,
                      style: style.textStyle.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  if (onToggleObscure != null)
                    InkResponse(
                      onTap: onToggleObscure,
                      radius: 20,
                      child: Semantics(
                        button: true,
                        label: obscure ? 'Show password' : 'Hide password',
                        child: AppIcon(
                          obscure ? AppIcons.eye : AppIcons.eyeOff,
                          size: style.iconSize,
                          color: style.iconColor,
                        ),
                      ),
                    ),
                  if (showChevron)
                    AppIcon(
                      AppIcons.chevronDown,
                      size: 14,
                      color: style.iconColor,
                    ),
                ],
              ),
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 6),
            child: Text(
              errorText!,
              style: AppText.body(size: 11.5, color: AppColors.error),
            ),
          ),
      ],
    );
  }
}

/// Field caption with optional red asterisk / "(Optional)" suffix.
class FieldLabel extends StatelessWidget {
  const FieldLabel(
    this.text, {
    super.key,
    required this.style,
    this.isRequired = false,
    this.isOptional = false,
    this.asteriskColor = AppColors.error,
  });

  final String text;
  final Color asteriskColor;
  final TextStyle style;
  final bool isRequired;
  final bool isOptional;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: text,
        style: style,
        children: [
          if (isRequired)
            TextSpan(
              text: ' *',
              style: style.copyWith(color: asteriskColor),
            ),
          if (isOptional)
            TextSpan(
              text: ' (Optional)',
              style: AppText.body(size: 12, color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }
}

/// "12/100" under a field (right-aligned).
class FieldCounter extends StatelessWidget {
  const FieldCounter({
    super.key,
    required this.controller,
    required this.max,
    required this.color,
  });

  final TextEditingController controller;
  final int max;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Align(
          alignment: Alignment.centerRight,
          child: Text(
            '${controller.text.length}/$max',
            style: AppText.body(size: 11, color: color),
          ),
        ),
      ),
    );
  }
}

/// Multi-line field with the same label / border look as [DesignerField]
/// and a character counter.
class DesignerTextArea extends StatelessWidget {
  const DesignerTextArea({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.style,
    required this.maxLength,
    this.isRequired = false,
    this.minHeight = 120,
    this.errorText,
    this.counterColor,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final DesignerFieldStyle style;
  final int maxLength;
  final bool isRequired;
  final double minHeight;
  final String? errorText;
  final Color? counterColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(
          label,
          style: style.labelStyle,
          isRequired: isRequired,
          asteriskColor: style.asteriskColor,
        ),
        SizedBox(height: style.labelGap),
        Container(
          constraints: BoxConstraints(minHeight: minHeight),
          padding: EdgeInsets.all(style.horizontalPadding),
          decoration: BoxDecoration(
            color: style.fillColor,
            borderRadius: BorderRadius.circular(style.radius),
            border: Border.all(
              color: errorText != null ? AppColors.error : style.borderColor,
            ),
          ),
          child: TextField(
            controller: controller,
            minLines: 3,
            maxLines: 8,
            maxLength: maxLength,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: style.textStyle.copyWith(height: 1.45),
            decoration: InputDecoration(
              isCollapsed: true,
              counterText: '',
              border: InputBorder.none,
              hintText: hint,
              hintStyle: style.hintStyle.copyWith(height: 1.4),
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 6),
            child: Text(
              errorText!,
              style: AppText.body(size: 11.5, color: AppColors.error),
            ),
          ),
        FieldCounter(
          controller: controller,
          max: maxLength,
          color:
              counterColor ?? style.hintStyle.color ?? AppColors.textSecondary,
        ),
      ],
    );
  }
}
