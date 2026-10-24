import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/services.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/notification_bell.dart';

/// The customer's bell everywhere (Home, Feed, Search, Bookings): the dot
/// follows the real unread count and a tap opens Notifications. Style
/// options pass straight to [NotificationBell].
class UserNotificationBell extends StatefulWidget {
  const UserNotificationBell({
    super.key,
    this.size = 40,
    this.iconSize = 20,
    this.outlined = true,
    this.dotColor = AppColors.like,
    this.dotSize = 8,
    this.dotBorderColor,
  });

  final double size;
  final double iconSize;
  final bool outlined;
  final Color dotColor;
  final double dotSize;
  final Color? dotBorderColor;

  @override
  State<UserNotificationBell> createState() => _UserNotificationBellState();
}

class _UserNotificationBellState extends State<UserNotificationBell> {
  @override
  void initState() {
    super.initState();
    Services.instance.userNotifications.ensureLoaded().ignore();
  }

  @override
  Widget build(BuildContext context) {
    final center = Services.instance.userNotifications;
    return ListenableBuilder(
      listenable: center,
      builder: (context, _) => NotificationBell(
        unreadCount: center.unreadCount,
        size: widget.size,
        iconSize: widget.iconSize,
        outlined: widget.outlined,
        dotColor: widget.dotColor,
        dotSize: widget.dotSize,
        dotBorderColor: widget.dotBorderColor,
        onTap: () => context.push(AppRoutes.userNotifications),
      ),
    );
  }
}
