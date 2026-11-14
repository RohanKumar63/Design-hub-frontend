import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../common/presentation/widgets/designer_field.dart';

/// Latitude and Longitude of the studio, side by side under the location
/// field (designer sign-up, store setup Basic Info). Read-only: filled by
/// "Use my current location" (GPS) or looked up from the typed place, so a
/// mistyped number can never move the pin. Shows "—" until found and a
/// spinner while [finding].
class PinFields extends StatelessWidget {
  const PinFields({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.style,
    this.finding = false,
  });

  final double? latitude;
  final double? longitude;
  final DesignerFieldStyle style;
  final bool finding;

  /// 6 decimals ≈ 10 cm: "26.768080".
  static String format(double? v) => v == null ? '' : v.toStringAsFixed(6);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _box('Latitude', latitude)),
        const SizedBox(width: 12),
        Expanded(child: _box('Longitude', longitude)),
      ],
    );
  }

  Widget _box(String label, double? value) {
    final text = format(value);
    return Semantics(
      label: '$label, ${text.isEmpty ? 'not set' : text}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(
            label,
            style: style.labelStyle,
            isRequired: false,
            isOptional: false,
            asteriskColor: style.asteriskColor,
          ),
          SizedBox(height: style.labelGap),
          Container(
            constraints: BoxConstraints(
              minHeight: style.height < 48 ? 48 : style.height,
            ),
            padding: EdgeInsets.symmetric(horizontal: style.horizontalPadding),
            decoration: BoxDecoration(
              // Greyed: filled by the app, not typed.
              color: AppColors.background,
              borderRadius: BorderRadius.circular(style.radius),
              border: Border.all(color: style.borderColor),
            ),
            child: Row(
              children: [
                AppIcon(
                  AppIcons.locateFixed,
                  size: style.iconSize,
                  color: style.iconColor,
                ),
                SizedBox(width: style.iconGap),
                Expanded(
                  child: finding
                      ? const Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : Text(
                          text.isEmpty ? '—' : text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.isEmpty
                              ? style.hintStyle
                              : style.textStyle,
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
