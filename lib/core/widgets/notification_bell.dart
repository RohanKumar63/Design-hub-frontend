import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import 'tap_target.dart';
import '../constants/app_icons.dart';
import 'app_icon.dart';

/// Round bell button with a dot while [unreadCount] > 0.
/// [outlined] = false drops the white circle (search screen header).
/// [showCount] = true draws a red number badge instead of the dot
/// (designer pages); counts above 9 show "9+".
class NotificationBell extends StatelessWidget {
  const NotificationBell({
    super.key,
    required this.unreadCount,
    this.size = 40,
    this.iconSize = 20,
    this.borderColor = AppColors.border,
    this.iconColor = AppColors.primary,
    this.outlined = true,
    this.dotColor = AppColors.secondaryFill,
    this.dotSize = 8,
    this.dotBorderColor,
    this.showCount = false,
    this.onTap,
  });

  final int unreadCount;
  final double size;
  final double iconSize;
  final Color borderColor;
  final Color iconColor;
  final bool outlined;
  final Color dotColor;
  final double dotSize;
  final Color? dotBorderColor;
  final bool showCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: unreadCount > 0
          ? 'Notifications, $unreadCount unread'
          : 'Notifications',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        // A small bell still gets a 48 px touch area when it can be tapped.
        child: MinTapArea(
          minWidth: onTap == null ? 0 : kMinTapTarget,
          minHeight: onTap == null ? 0 : kMinTapTarget,
          child: Container(
            width: size,
            height: size,
            decoration: outlined
                ? BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: borderColor),
                  )
                : null,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                AppIcon(AppIcons.bell, size: iconSize, color: iconColor),
                if (unreadCount > 0 && showCount)
                  Positioned(
                    right: -3,
                    top: -3,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 15),
                      height: 15,
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: dotColor,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        unreadCount > 9 ? '9+' : '$unreadCount',
                        style: AppText.body(
                          size: 10,
                          weight: FontWeight.w700,
                          color: AppColors.surface,
                          height: 1,
                        ),
                      ),
                    ),
                  )
                else if (unreadCount > 0)
                  Positioned(
                    right: size * 0.25,
                    top: size * 0.2,
                    child: Container(
                      width: dotSize,
                      height: dotSize,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                        border: dotBorderColor == null
                            ? null
                            : Border.all(color: dotBorderColor!),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
