import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../core/session/session.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/app_logo.dart';
import '../../../../../core/widgets/notification_bell.dart';
import '../../domain/designer_account.dart';

/// Gives every designer page the signed-in [DesignerAccount] that
/// `DesignerShell` loaded once. `null` while loading or if it failed.
class DesignerAccountScope extends InheritedWidget {
  const DesignerAccountScope({
    super.key,
    required this.account,
    required super.child,
  });

  final DesignerAccount? account;

  static DesignerAccount? of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<DesignerAccountScope>()
      ?.account;

  @override
  bool updateShouldNotify(DesignerAccountScope oldWidget) =>
      oldWidget.account != account;
}

/// Header row of the designer pages: [leading] (logo by default) on the left,
/// notification bell + avatar on the right.
class DesignerTopBar extends StatelessWidget {
  const DesignerTopBar({
    super.key,
    this.leading,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 12),
    this.showCountBadge = true,
    this.avatarSize = 34,
    this.bellOpensNotifications = true,
  });

  final Widget? leading;
  final EdgeInsets padding;

  /// Red number badge (most pages) or a plain dot (dashboard).
  final bool showCountBadge;
  final double avatarSize;

  /// false on the Notifications page itself.
  final bool bellOpensNotifications;

  @override
  Widget build(BuildContext context) {
    final account = DesignerAccountScope.of(context);
    final notifications = Services.instance.designerNotifications
      ..ensureLoaded();
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Flexible(
            // Shrinks on narrow phones instead of pushing the bell off.
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: leading ?? AppLogo.inline(),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Same unread count on every page (NotificationCenter).
          ListenableBuilder(
            listenable: notifications,
            builder: (context, _) => NotificationBell(
              unreadCount: notifications.unreadCount,
              outlined: false,
              size: 30,
              iconSize: 22,
              iconColor: AppColors.primary,
              dotColor: AppColors.error,
              showCount: showCountBadge,
              onTap: bellOpensNotifications
                  ? () => context.push(AppRoutes.designerNotifications)
                  : null,
            ),
          ),
          // The bell's touch area already adds space around it.
          const SizedBox(width: 4),
          Semantics(
            button: true,
            label: 'My profile',
            excludeSemantics: true,
            child: ListenableBuilder(
              listenable: Session.changes,
              builder: (context, _) {
                final avatar = (Session.avatarUrl?.isNotEmpty ?? false)
                    ? Session.avatarUrl
                    : account?.avatarUrl;
                return GestureDetector(
                  onTap: () => context.go(AppRoutes.designerAccount),
                  child: ClipOval(
                    child: AppImage(
                      avatar,
                      width: avatarSize,
                      height: avatarSize,
                      semanticLabel: account?.name ?? Session.fullName,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// "‹ Back" link used as [DesignerTopBar.leading] on sub-pages.
class DesignerBackLink extends StatelessWidget {
  const DesignerBackLink({super.key, required this.onTap, this.color});

  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    return Semantics(
      button: true,
      label: 'Back',
      // The visible word is the label; don't read "Back" twice.
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(AppIcons.chevronLeft, size: 20, color: c),
              const SizedBox(width: 4),
              Text(
                'Back',
                style: AppText.body(
                  size: 14,
                  weight: FontWeight.w500,
                  color: c,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
