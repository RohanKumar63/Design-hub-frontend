import 'package:flutter/material.dart';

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
  });

  final Widget? leading;
  final EdgeInsets padding;

  /// Red number badge (most pages) or a plain dot (dashboard).
  final bool showCountBadge;
  final double avatarSize;

  @override
  Widget build(BuildContext context) {
    final account = DesignerAccountScope.of(context);
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Flexible(
            child: Align(
              alignment: Alignment.centerLeft,
              child: leading ?? AppLogo.inline(),
            ),
          ),
          const SizedBox(width: 12),
          // TODO(confirm): open the designer notifications page once designed.
          NotificationBell(
            unreadCount: account?.unreadNotifications ?? 0,
            outlined: false,
            size: 30,
            iconSize: 22,
            iconColor: AppColors.navLabelActive,
            dotColor: AppColors.badgeRed,
            showCount: showCountBadge,
          ),
          const SizedBox(width: 14),
          // TODO(confirm): open the designer profile once designed.
          ClipOval(
            child: AppImage(
              account?.avatarUrl,
              width: avatarSize,
              height: avatarSize,
              semanticLabel: account?.name,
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
    final c = color ?? AppColors.detailsGreen;
    return Semantics(
      button: true,
      label: 'Back',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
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
