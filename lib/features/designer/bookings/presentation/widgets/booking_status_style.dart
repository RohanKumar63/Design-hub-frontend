import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../domain/designer_booking.dart';

/// Badge colours and icon per status, shared by the history list and the
/// details page.
extension BookingStatusStyle on DesignerBookingStatus {
  Color get background => switch (this) {
    DesignerBookingStatus.confirmed => AppColors.infoBg,
    DesignerBookingStatus.completed => AppColors.successBg,
    DesignerBookingStatus.cancelled => AppColors.errorBg,
  };

  Color get foreground => switch (this) {
    DesignerBookingStatus.confirmed => AppColors.info,
    DesignerBookingStatus.completed => AppColors.success,
    DesignerBookingStatus.cancelled => AppColors.error,
  };

  String get icon => switch (this) {
    DesignerBookingStatus.confirmed => AppIcons.clock,
    DesignerBookingStatus.completed => AppIcons.circleCheck,
    DesignerBookingStatus.cancelled => AppIcons.circleX,
  };

  /// The details page shows "Confirmed" in green (Figma 125:5).
  Color get detailBackground => this == DesignerBookingStatus.confirmed
      ? AppColors.successBg
      : background;

  Color get detailForeground =>
      this == DesignerBookingStatus.confirmed ? AppColors.success : foreground;

  String get detailIcon =>
      this == DesignerBookingStatus.confirmed ? AppIcons.circleCheck : icon;
}
