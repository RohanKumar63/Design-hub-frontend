import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/app_features.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../../../../core/widgets/state_views.dart';
import '../../../../../core/widgets/tap_target.dart';
import '../../domain/user_notification.dart';
import '../user_notification_center.dart';

/// USER Notifications: filter chips, rows grouped by day, "Mark all as
/// read" and a shortcut to notification settings. A tap marks the row read
/// and opens what it is about (booking, store, post, reel, coins).
class UserNotificationsScreen extends StatefulWidget {
  const UserNotificationsScreen({super.key, this.center});

  /// `null` = the app-wide one from [Services].
  final UserNotificationCenter? center;

  @override
  State<UserNotificationsScreen> createState() =>
      _UserNotificationsScreenState();
}

class _UserNotificationsScreenState extends State<UserNotificationsScreen> {
  UserNotificationCenter get _center =>
      widget.center ?? Services.instance.userNotifications;

  UserNotificationFilter _filter = UserNotificationFilter.all;

  @override
  void initState() {
    super.initState();
    // Fresh list every time the page opens.
    _center.refresh();
  }

  void _toast(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  /// Bookings, the store page and Coins live inside the bottom-bar tabs:
  /// `go` switches to that tab (stacking a tab page on this full-screen page
  /// breaks the navigator). Posts and reels are full screen, so `push`.
  void _open(UserNotification n) {
    if (!n.read) _center.markRead(n.id);
    final designer = n.designerId;
    switch (n.type) {
      case UserNotificationType.appointmentReminder ||
              UserNotificationType.bookingConfirmed
          when n.bookingId != null:
        context.go(AppRoutes.userBooking(n.bookingId!));
      case UserNotificationType.reviewRequest when designer != null:
        context.go(AppRoutes.designerProfile(designer));
      case UserNotificationType.newPost when designer != null:
        context.push(
          AppRoutes.designerPosts(designer, startPostId: n.contentId),
        );
      case UserNotificationType.newReel when designer != null:
        context.push(
          AppRoutes.designerReels(designer, startReelId: n.contentId),
        );
      case UserNotificationType.coins:
        context.go(AppRoutes.userCoins);
      case UserNotificationType.offer:
        context.go(AppRoutes.home);
      default:
        break;
    }
  }

  Future<void> _markAll() async {
    final ok = await _center.markAllRead();
    if (mounted) _toast(ok ? 'All caught up' : 'Could not update. Try again.');
  }

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Notifications',
      subtitle: 'Your bookings, designers you follow and rewards.',
      trailing: IconButton(
        tooltip: 'Notification settings',
        onPressed: () => context.push(AppRoutes.userNotificationSettings),
        icon: const AppIcon(
          AppIcons.settings,
          size: 22,
          color: AppColors.primary,
        ),
      ),
      children: [
        ListenableBuilder(
          listenable: _center,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Filters(
                      current: _filter,
                      onChanged: (f) => setState(() => _filter = f),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: _MarkAll(
                  enabled: _center.unreadCount > 0,
                  onTap: _markAll,
                ),
              ),
              ..._body(),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _body() {
    if (!_center.isLoaded) {
      if (_center.error != null) {
        return [
          ErrorState(
            message: 'Could not load notifications.',
            onRetry: _center.refresh,
          ),
        ];
      }
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    final shown = _center.items.where((n) => _filter.matches(n.type)).toList();
    if (shown.isEmpty) {
      return [
        EmptyState(
          icon: AppIcons.bell,
          message: _filter == UserNotificationFilter.all
              ? "You're all caught up."
              : 'No ${_filter.label.toLowerCase()} notifications.',
        ),
      ];
    }
    final groups = <String, List<UserNotification>>{};
    for (final n in shown) {
      (groups[_groupOf(n.createdAt)] ??= []).add(n);
    }
    return [
      for (final MapEntry(key: title, value: items) in groups.entries) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 6, 2, 10),
          child: Text(
            title,
            style: AppText.heading(
              size: 18,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        _GroupCard(items: items, onTap: _open),
        const SizedBox(height: 18),
      ],
    ];
  }

  /// Today / Yesterday / This Week / Earlier.
  static String _groupOf(DateTime t) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = today.difference(DateTime(t.year, t.month, t.day)).inDays;
    if (days <= 0) return 'Today';
    if (days == 1) return 'Yesterday';
    if (days < 7) return 'This Week';
    return 'Earlier';
  }
}

class _MarkAll extends StatelessWidget {
  const _MarkAll({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Mark all as read',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: MinTapArea(
          minWidth: 0,
          child: Opacity(
            opacity: enabled ? 1 : 0.4,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppIcon(
                  AppIcons.check,
                  size: 14,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 4),
                Text(
                  'Mark all as read',
                  style: AppText.body(
                    size: 12,
                    weight: FontWeight.w600,
                    color: AppColors.primary,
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

/// All four chips always visible: they wrap onto a second line on narrow
/// phones instead of scrolling off the edge.
class _Filters extends StatelessWidget {
  const _Filters({required this.current, required this.onChanged});

  final UserNotificationFilter current;
  final ValueChanged<UserNotificationFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        for (final f in UserNotificationFilter.shown(
          booking: AppFeatures.instance.booking,
        ))
          Semantics(
            button: true,
            selected: f == current,
            label: f.label,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => onChanged(f),
              behavior: HitTestBehavior.opaque,
              // 36 px chip in a 48 px tap area.
              child: SizedBox(
                height: 48,
                child: Center(
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: f == current
                          ? AppColors.primary
                          : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      f.label,
                      style: AppText.body(
                        size: 13,
                        weight: f == current
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: f == current
                            ? AppColors.onPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.items, required this.onTap});

  final List<UserNotification> items;
  final ValueChanged<UserNotification> onTap;

  @override
  Widget build(BuildContext context) {
    return PageCard(
      padding: EdgeInsets.zero,
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.divider),
            _Row(item: items[i], onTap: () => onTap(items[i])),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.item, required this.onTap});

  final UserNotification item;
  final VoidCallback onTap;

  static (String, Color, Color) _look(UserNotificationType t) => switch (t) {
    UserNotificationType.appointmentReminder => (
      AppIcons.clock,
      AppColors.warning,
      AppColors.warningBg,
    ),
    UserNotificationType.bookingConfirmed => (
      AppIcons.calendarCheck,
      AppColors.success,
      AppColors.successBg,
    ),
    UserNotificationType.reviewRequest => (
      AppIcons.star,
      AppColors.secondary,
      AppColors.secondaryLight,
    ),
    UserNotificationType.newPost => (
      AppIcons.image,
      AppColors.accent,
      AppColors.accentBg,
    ),
    UserNotificationType.newReel => (
      AppIcons.circlePlay,
      AppColors.accent,
      AppColors.accentBg,
    ),
    UserNotificationType.coins => (
      AppIcons.coins,
      AppColors.secondary,
      AppColors.secondaryLight,
    ),
    UserNotificationType.offer => (
      AppIcons.gift,
      AppColors.error,
      AppColors.errorBg,
    ),
    UserNotificationType.system => (
      AppIcons.bell,
      AppColors.primary,
      AppColors.primaryLight,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (icon, color, bg) = _look(item.type);
    return Semantics(
      button: true,
      label:
          '${item.read ? '' : 'Unread. '}${item.title}. ${item.body}. '
          '${Formatters.notificationTime(item.createdAt)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          // Unread rows are lightly tinted.
          color: item.read
              ? null
              : AppColors.primaryLight.withValues(alpha: 0.5),
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Center(child: AppIcon(icon, size: 20, color: color)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: AppText.body(
                        size: 14,
                        weight: item.read ? FontWeight.w600 : FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      Formatters.notificationTime(item.createdAt),
                      style: AppText.body(size: 11, color: AppColors.textHint),
                    ),
                  ],
                ),
              ),
              if (!item.read) ...[
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.like,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
