import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../constants/app_icons.dart';
import 'app_icon.dart';

/// Round bell button with a dot while [unreadCount] > 0.
class NotificationBell extends StatelessWidget {
  const NotificationBell({
    super.key,
    required this.unreadCount,
    this.size = 40,
    this.iconSize = 20,
    this.borderColor = AppColors.borderBell,
    this.iconColor = AppColors.tealDeep,
    this.onTap,
  });

  final int unreadCount;
  final double size;
  final double iconSize;
  final Color borderColor;
  final Color iconColor;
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
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: borderColor),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              AppIcon(AppIcons.bell, size: iconSize, color: iconColor),
              if (unreadCount > 0)
                Positioned(
                  right: size * 0.25,
                  top: size * 0.2,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.goldBright,
                      shape: BoxShape.circle,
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
