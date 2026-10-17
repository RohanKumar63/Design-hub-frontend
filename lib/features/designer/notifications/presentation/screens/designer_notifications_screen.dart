import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../domain/designer_notification.dart';
import '../notification_center.dart';

/// DESIGNER Notifications (Figma 128:6): filter chips, rows grouped by
/// day, "Mark all as read". A tap marks the row read and opens what it is
/// about (booking, portfolio, bookings list).
class DesignerNotificationsScreen extends StatefulWidget {
  const DesignerNotificationsScreen({super.key, this.center});

  /// `null` = the app-wide one from [Services].
  final NotificationCenter? center;

  @override
  State<DesignerNotificationsScreen> createState() =>
      _DesignerNotificationsScreenState();
}

class _DesignerNotificationsScreenState
    extends State<DesignerNotificationsScreen> {
  NotificationCenter get _center =>
      widget.center ?? Services.instance.designerNotifications;

  NotificationFilter _filter = NotificationFilter.all;

  @override
  void initState() {
    super.initState();
    // Fresh list every time the page opens.
    _center.refresh();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _open(DesignerNotification n) async {
    if (!n.read) _center.markRead(n.id);
    switch (n.type) {
      case NotificationType.bookingRequest || NotificationType.bookingConfirmed
          when n.bookingId != null:
        context.push(AppRoutes.designerHomeBooking(n.bookingId!));
      case NotificationType.weeklySummary:
        context.go(AppRoutes.designerBookings);
      case NotificationType.portfolio:
        context.go(AppRoutes.designerPortfolio);
      // TODO(confirm): messages, reviews, payments and offers have no
      // designer pages yet.
      case NotificationType.message:
        _toast('Messages coming soon');
      case NotificationType.review:
        _toast('Reviews coming soon');
      case NotificationType.payment:
        _toast('Payments coming soon');
      default:
        break;
    }
  }

  Future<void> _markAll() async {
    final ok = await _center.markAllRead();
    if (mounted) {
      _toast(ok ? 'All caught up' : 'Could not update. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const DesignerTopBar(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 8),
              avatarSize: 34,
              bellOpensNotifications: false,
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: _center,
                builder: (context, _) => RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _center.refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      16,
                      8,
                      16,
                      designerNavClearance(context),
                    ),
                    children: [
                      _Header(
                        canMarkAll: _center.unreadCount > 0,
                        onMarkAll: _markAll,
                      ),
                      const SizedBox(height: 16),
                      _Filters(
                        current: _filter,
                        onChanged: (f) => setState(() => _filter = f),
                      ),
                      const SizedBox(height: 14),
                      ..._body(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _body() {
    if (!_center.isLoaded) {
      if (_center.error != null) {
        return [
          DesignerMessage(
            text: 'Could not load notifications.',
            actionLabel: 'Retry',
            onAction: _center.refresh,
          ),
        ];
      }
      return const [DesignerLoading()];
    }
    final shown = _center.items.where((n) => _filter.matches(n.type)).toList();
    if (shown.isEmpty) {
      return [
        DesignerMessage(
          text: _filter == NotificationFilter.all
              ? "You're all caught up."
              : 'No ${_filter.label.toLowerCase()} notifications.',
        ),
      ];
    }
    final groups = <String, List<DesignerNotification>>{};
    for (final n in shown) {
      (groups[_groupOf(n.createdAt)] ??= []).add(n);
    }
    return [
      for (final MapEntry(key: title, value: items) in groups.entries) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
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

class _Header extends StatelessWidget {
  const _Header({required this.canMarkAll, required this.onMarkAll});

  final bool canMarkAll;
  final VoidCallback onMarkAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Notifications',
                style: AppText.heading(
                  size: 30,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Stay updated with your bookings, messages and more.',
                style: AppText.body(size: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          enabled: canMarkAll,
          label: 'Mark all as read',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: canMarkAll ? onMarkAll : null,
            behavior: HitTestBehavior.opaque,
            child: Opacity(
              opacity: canMarkAll ? 1 : 0.4,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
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
                        size: 11,
                        weight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.current, required this.onChanged});

  final NotificationFilter current;
  final ValueChanged<NotificationFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: NotificationFilter.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final f = NotificationFilter.values[i];
          final selected = f == current;
          return Semantics(
            button: true,
            selected: selected,
            label: f.label,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => onChanged(f),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary
                      : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  f.label,
                  style: AppText.body(
                    size: 12,
                    weight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected
                        ? AppColors.surface
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.items, required this.onTap});

  final List<DesignerNotification> items;
  final ValueChanged<DesignerNotification> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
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

  final DesignerNotification item;
  final VoidCallback onTap;

  static (String, Color, Color) _look(NotificationType t) => switch (t) {
    NotificationType.bookingRequest || NotificationType.bookingConfirmed => (
      AppIcons.calendar,
      AppColors.success,
      AppColors.successBg,
    ),
    NotificationType.message => (
      AppIcons.messageSquare,
      AppColors.info,
      AppColors.infoBg,
    ),
    NotificationType.review => (
      AppIcons.star,
      AppColors.warning,
      AppColors.warningBg,
    ),
    NotificationType.payment => (
      AppIcons.creditCard,
      AppColors.error,
      AppColors.errorBg,
    ),
    NotificationType.portfolio => (
      AppIcons.image,
      AppColors.accent,
      AppColors.accentBg,
    ),
    NotificationType.feature => (
      AppIcons.megaphone,
      AppColors.success,
      AppColors.successBg,
    ),
    NotificationType.weeklySummary => (
      AppIcons.trendingUp,
      AppColors.warning,
      AppColors.warningBg,
    ),
    NotificationType.system => (
      AppIcons.bell,
      AppColors.error,
      AppColors.errorBg,
    ),
    NotificationType.offer => (
      AppIcons.gift,
      AppColors.accent,
      AppColors.accentBg,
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
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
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
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.body,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 104),
                child: Text(
                  Formatters.notificationTime(item.createdAt),
                  textAlign: TextAlign.right,
                  style: AppText.body(
                    size: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              if (!item.read) ...[
                const SizedBox(width: 6),
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
              const SizedBox(width: 6),
              const AppIcon(
                AppIcons.chevronRight,
                size: 16,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
