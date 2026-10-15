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
    this.fillColor = Colors.white,
    this.labelGap = 6,
    this.asteriskColor = AppColors.requiredRed,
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
    borderColor: AppColors.fieldBorderWarm,
    iconSize: 16,
    iconColor: AppColors.graySage,
    horizontalPadding: 14,
    iconGap: 10,
    labelStyle: AppText.body(
      size: 12,
      weight: FontWeight.w700,
      color: AppColors.forest,
    ),
    textStyle: AppText.body(
      size: 13,
      weight: FontWeight.w500,
      color: AppColors.forest,
    ),
    hintStyle: AppText.body(
      size: 13,
      weight: FontWeight.w500,
      color: AppColors.graySage,
    ),
  );

  /// Designer edit profile (Figma 124:5).
  static final DesignerFieldStyle editProfile = DesignerFieldStyle(
    height: 46,
    radius: 8,
    borderColor: AppColors.editLine,
    iconSize: 18,
    iconColor: AppColors.editInk,
    horizontalPadding: 16,
    iconGap: 10,
    asteriskColor: AppColors.requiredStar,
    labelStyle: AppText.body(
      size: 13,
      weight: FontWeight.w600,
      color: AppColors.editInk,
    ),
    textStyle: AppText.body(
      size: 14,
      weight: FontWeight.w500,
      color: AppColors.editInk,
    ),
    hintStyle: AppText.body(
      size: 14,
      weight: FontWeight.w500,
      color: AppColors.editMuted,
    ),
  );

  /// Designer change password (Figma 124:891).
  static final DesignerFieldStyle password = DesignerFieldStyle(
    height: 48,
    radius: 10,
    borderColor: AppColors.passwordLine,
    iconSize: 18,
    iconColor: AppColors.passwordMuted,
    horizontalPadding: 16,
    iconGap: 12,
    labelGap: 8,
    asteriskColor: AppColors.requiredStar,
    labelStyle: AppText.body(
      size: 14,
      weight: FontWeight.w600,
      color: AppColors.passwordInk,
    ),
    textStyle: AppText.body(size: 14, color: AppColors.passwordInk),
    hintStyle: AppText.body(size: 14, color: AppColors.passwordMuted),
  );

  /// Store setup, step 1 (Figma 55:1696).
  static final DesignerFieldStyle storeBasic = DesignerFieldStyle(
    height: 48,
    radius: 10,
    borderColor: AppColors.borderStone,
    iconSize: 20,
    iconColor: AppColors.inkDeep,
    horizontalPadding: 16,
    iconGap: 12,
    fillColor: Colors.transparent,
    labelGap: 8,
    labelStyle: AppText.body(
      size: 13,
      weight: FontWeight.w600,
      color: AppColors.inkDeep,
    ),
    textStyle: AppText.body(size: 13, color: AppColors.inkDeep),
    hintStyle: AppText.body(size: 13, color: AppColors.placeholderSage),
  );

  /// Add / Edit Service (Figma 125:811).
  static final DesignerFieldStyle serviceForm = DesignerFieldStyle(
    height: 48,
    radius: 12,
    borderColor: AppColors.serviceFormLine,
    iconSize: 18,
    iconColor: AppColors.serviceFormMuted,
    horizontalPadding: 16,
    iconGap: 10,
    labelGap: 8,
    asteriskColor: AppColors.serviceFormStar,
    labelStyle: AppText.body(
      size: 14,
      weight: FontWeight.w700,
      color: AppColors.serviceFormInk,
    ),
    textStyle: AppText.body(size: 14, color: AppColors.serviceFormInk),
    hintStyle: AppText.body(size: 14, color: AppColors.serviceFormMuted),
  );

  /// Edit Portfolio Image (Figma 108:4).
  static final DesignerFieldStyle portfolioForm = DesignerFieldStyle(
    height: 44,
    radius: 10,
    borderColor: AppColors.portfolioFormLine,
    iconSize: 16,
    iconColor: AppColors.portfolioFormInk,
    horizontalPadding: 14,
    iconGap: 8,
    labelGap: 6,
    asteriskColor: AppColors.portfolioFormStar,
    labelStyle: AppText.body(
      size: 13,
      weight: FontWeight.w700,
      color: AppColors.portfolioFormInk,
    ),
    textStyle: AppText.body(size: 13, color: AppColors.portfolioFormInk),
    hintStyle: AppText.body(size: 13, color: AppColors.portfolioFormMuted),
  );

  /// Store setup, step 2 (Figma 55:1824).
  static final DesignerFieldStyle services = DesignerFieldStyle(
    height: 44,
    radius: 8,
    borderColor: AppColors.borderMoss,
    iconSize: 18,
    iconColor: AppColors.emeraldDeep,
    horizontalPadding: 12,
    iconGap: 8,
    asteriskColor: AppColors.errorRed,
    labelStyle: AppText.body(
      size: 13,
      weight: FontWeight.w600,
      color: AppColors.inkMoss,
    ),
    textStyle: AppText.body(size: 14, color: AppColors.inkMoss),
    hintStyle: AppText.body(size: 14, color: AppColors.mutedMoss),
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
                  color: hasError ? AppColors.errorRed : style.borderColor,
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
              style: AppText.body(size: 11.5, color: AppColors.errorRed),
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
    this.asteriskColor = AppColors.requiredRed,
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
              style: AppText.body(size: 12, color: AppColors.mutedStone),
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
              color: errorText != null ? AppColors.errorRed : style.borderColor,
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
              style: AppText.body(size: 11.5, color: AppColors.errorRed),
            ),
          ),
        FieldCounter(
          controller: controller,
          max: maxLength,
          color: counterColor ?? style.hintStyle.color ?? AppColors.mutedGrey,
        ),
      ],
    );
  }
}
