import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../constants/app_icons.dart';
import 'app_icon.dart';

/// Round bell button with a dot while [unreadCount] > 0.
/// [outlined] = false drops the white circle (search screen header).
class NotificationBell extends StatelessWidget {
  const NotificationBell({
    super.key,
    required this.unreadCount,
    this.size = 40,
    this.iconSize = 20,
    this.borderColor = AppColors.borderBell,
    this.iconColor = AppColors.tealDeep,
    this.outlined = true,
    this.dotColor = AppColors.goldBright,
    this.dotSize = 8,
    this.dotBorderColor,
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
        child: Container(
          width: size,
          height: size,
          decoration: outlined
              ? BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor),
                )
              : null,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AppIcon(AppIcons.bell, size: iconSize, color: iconColor),
              if (unreadCount > 0)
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
    );
  }
}
