import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/widgets/tap_target.dart';
import '../../../../../core/widgets/hide_on_scroll.dart';
import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/app_logo.dart';
import '../../../../../core/widgets/soon_badge.dart';
import '../../../bookings/domain/designer_booking.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../domain/designer_dashboard.dart';

/// DESIGNER home tab: store overview, quick actions, upcoming bookings
/// (Figma 680:54).
class DesignerDashboardScreen extends StatefulWidget {
  const DesignerDashboardScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerDashboardRepository? repository;

  @override
  State<DesignerDashboardScreen> createState() =>
      _DesignerDashboardScreenState();
}

class _DesignerDashboardScreenState extends State<DesignerDashboardScreen> {
  DesignerDashboardRepository get _repository =>
      widget.repository ?? Services.instance.designerDashboard;

  late Future<DesignerDashboard> _data = _repository.loadDashboard();

  void _retry() => setState(() => _data = _repository.loadDashboard());

  void _soon(String what) => showDesignerComingSoon(context, what);

  /// Opens a Create Post / Reel editor; on success refreshes the counts.
  Future<void> _create(String route, String done) async {
    final result = await context.push<Object?>(route);
    if (result == null || !mounted) return;
    _retry();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(done)));
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            HideOnScrollHeader(
              child: DesignerTopBar(
                leading: AppLogo.inline(subtitle: 'Designer Panel'),
                padding: const EdgeInsets.fromLTRB(25, 8, 25, 8),
                showCountBadge: false,
                avatarSize: 38,
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () async {
                  _retry();
                  try {
                    await _data;
                  } catch (_) {
                    // The FutureBuilder shows the error state.
                  }
                },
                child: FutureBuilder<DesignerDashboard>(
                  future: _data,
                  builder: (context, snapshot) {
                    final Widget body;
                    if (snapshot.connectionState != ConnectionState.done) {
                      body = const DesignerLoading();
                    } else if (snapshot.hasError) {
                      body = DesignerMessage(
                        text: 'Could not load your dashboard.',
                        actionLabel: 'Retry',
                        onAction: _retry,
                      );
                    } else {
                      body = _Content(
                        data: snapshot.requireData,
                        onViewStore: () =>
                            context.push(AppRoutes.designerStore),
                        onAction: (a) => switch (a) {
                          _QuickAction.manageStore => context.go(
                            AppRoutes.designerServices,
                          ),
                          _QuickAction.createPost => _create(
                            AppRoutes.designerPostNew,
                            'Post published',
                          ),
                          _QuickAction.createReel => _create(
                            AppRoutes.designerReelNew,
                            'Reel posted',
                          ),
                          _ => _soon(a.label),
                        },
                        onPosts: () =>
                            context.push('${AppRoutes.designerStore}?tab=post'),
                        onReels: () =>
                            context.push(AppRoutes.designerReelsManage),
                        onViewAll: () => context.go(AppRoutes.designerBookings),
                        onBooking: (b) =>
                            context.push(AppRoutes.designerHomeBooking(b.id)),
                      );
                    }
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        25,
                        0,
                        25,
                        designerNavClearance(context),
                      ),
                      children: [body],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _QuickAction {
  createPost('Create\nPost', 'Create Post', AppIcons.plus),
  createReel('Create\nReel', 'Create Reel', AppIcons.circlePlay),
  manageStore('Manage\nStore', 'Manage Store', AppIcons.store),
  viewAnalytics('View\nAnalytics', 'Analytics', AppIcons.chartColumn);

  const _QuickAction(this.tileLabel, this.label, this.icon);

  final String tileLabel;
  final String label;
  final String icon;
}

class _Content extends StatelessWidget {
  const _Content({
    required this.data,
    required this.onViewStore,
    required this.onAction,
    required this.onPosts,
    required this.onReels,
    required this.onViewAll,
    required this.onBooking,
  });

  final DesignerDashboard data;
  final VoidCallback onViewStore;
  final ValueChanged<_QuickAction> onAction;

  /// Opens the designer's own posts (store Post tab).
  final VoidCallback onPosts;

  /// Opens the designer's reels to manage.
  final VoidCallback onReels;
  final VoidCallback onViewAll;
  final ValueChanged<DesignerBooking> onBooking;

  @override
  Widget build(BuildContext context) {
    final bookings = data.upcomingBookings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 4),
        _StoreBanner(store: data.store, onViewStore: onViewStore),
        const SizedBox(height: 10),
        _StatsRow(stats: data.stats, onPosts: onPosts, onReels: onReels),
        const SizedBox(height: 20),
        const _SectionTitle('Quick Actions'),
        const SizedBox(height: 8),
        _QuickActions(onTap: onAction),
        const SizedBox(height: 20),
        Row(
          children: [
            const Expanded(child: _SectionTitle('Upcoming Bookings')),
            if (bookings.isNotEmpty) _ViewAll(onTap: onViewAll),
          ],
        ),
        const SizedBox(height: 9),
        if (bookings.isEmpty)
          DesignerMessage(
            text: 'No upcoming bookings yet.',
            actionLabel: 'Set your availability',
            onAction: () => context.push(AppRoutes.designerAvailability),
          )
        else
          for (final b in bookings) ...[
            _BookingTile(booking: b, onTap: () => onBooking(b)),
            const SizedBox(height: 6),
          ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppText.heading(
        size: 19,
        weight: FontWeight.w600,
        color: AppColors.textPrimary,
        height: 22 / 19,
      ),
    );
  }
}

class _ViewAll extends StatelessWidget {
  const _ViewAll({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 17),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'View All',
                style: AppText.body(
                  size: 10,
                  weight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 5),
              const AppIcon(
                AppIcons.arrowRight,
                size: 13,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoreBanner extends StatelessWidget {
  const _StoreBanner({required this.store, required this.onViewStore});

  final StoreOverview store;
  final VoidCallback onViewStore;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: Container(
        color: AppColors.bannerBrown,
        constraints: const BoxConstraints(minHeight: 144),
        child: Stack(
          children: [
            // Photo fills the right part; the brown shading fades it into
            // the text side.
            Positioned.fill(
              child: Row(
                children: [
                  const Spacer(flex: 39),
                  Expanded(
                    flex: 61,
                    child: AppImage(
                      store.bannerUrl,
                      alignment: Alignment.topCenter,
                    ),
                  ),
                ],
              ),
            ),
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: 0.76,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.bannerShadeStart,
                        AppColors.bannerShadeMid,
                        AppColors.bannerShadeEnd,
                      ],
                      stops: [0, 0.75, 1],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: FractionallySizedBox(
                widthFactor: 0.82,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      store.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.heading(
                        size: 25,
                        weight: FontWeight.w600,
                        color: AppColors.surface,
                        height: 1.2,
                      ),
                    ),
                    if (store.tagline?.isNotEmpty ?? false) ...[
                      const SizedBox(height: 5),
                      Text(
                        store.tagline!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 12,
                          color: AppColors.onPrimary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Semantics(
                      button: true,
                      child: GestureDetector(
                        onTap: onViewStore,
                        behavior: HitTestBehavior.opaque,
                        child: MinTapArea(
                          minWidth: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: AppColors.onPrimary),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'View Store',
                                  style: AppText.body(
                                    size: 10,
                                    weight: FontWeight.w500,
                                    color: AppColors.surface,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const AppIcon(
                                  AppIcons.arrowRight,
                                  size: 13,
                                  color: AppColors.surface,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.stats,
    required this.onPosts,
    required this.onReels,
  });

  final StoreStats stats;
  final VoidCallback onPosts;
  final VoidCallback onReels;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      (
        AppIcons.image,
        AppColors.primary,
        AppColors.primaryLight,
        stats.posts,
        'Posts',
      ),
      (
        AppIcons.circlePlay,
        AppColors.warning,
        AppColors.warningBg,
        stats.reels,
        'Reels',
      ),
      (
        AppIcons.eye,
        AppColors.accent,
        AppColors.accentBg,
        stats.totalViews,
        'Total Views',
      ),
      (
        AppIcons.users,
        AppColors.like,
        AppColors.background,
        stats.followers,
        'Followers',
      ),
    ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: Semantics(
                button: i < 2,
                child: GestureDetector(
                  // Posts and Reels open their pages; views/followers have
                  // no page yet.
                  onTap: switch (i) {
                    0 => onPosts,
                    1 => onReels,
                    _ => null,
                  },
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 83),
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 2,
                    ),
                    decoration: BoxDecoration(
                      color: tiles[i].$3,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppIcon(tiles[i].$1, size: 21, color: tiles[i].$2),
                        const SizedBox(height: 3),
                        Text(
                          Formatters.compactCount(tiles[i].$4),
                          maxLines: 1,
                          style: AppText.heading(
                            size: 17,
                            weight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tiles[i].$5,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onTap});

  final ValueChanged<_QuickAction> onTap;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final a in _QuickAction.values) ...[
            if (a.index > 0) const SizedBox(width: 6),
            Expanded(
              child: _ActionTile(action: a, onTap: () => onTap(a)),
            ),
          ],
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.action, required this.onTap});

  final _QuickAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The first tile is the primary action and is filled.
    final primary = action == _QuickAction.createPost;
    final fg = primary ? AppColors.onPrimary : AppColors.primary;
    // Analytics is not built yet.
    final soon = action == _QuickAction.viewAnalytics;
    return Semantics(
      button: true,
      label: action.label,
      hint: soon ? 'Coming soon' : null,
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: primary ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(9),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 14,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(9),
            child: Container(
              constraints: const BoxConstraints(minHeight: 87),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppIcon(action.icon, size: 24, color: fg),
                  const SizedBox(height: 6),
                  Text(
                    action.tileLabel,
                    textAlign: TextAlign.center,
                    style: AppText.body(
                      size: 10,
                      weight: FontWeight.w500,
                      color: fg,
                      height: 1.35,
                    ),
                  ),
                  if (soon) ...[const SizedBox(height: 4), const SoonBadge()],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BookingTile extends StatelessWidget {
  const _BookingTile({required this.booking, required this.onTap});

  final DesignerBooking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final meta = AppText.body(size: 10, color: AppColors.textSecondary);
    return Material(
      color: AppColors.onPrimary.withValues(alpha: 0.6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: AppImage(booking.thumbnailUrl, width: 57, height: 53.5),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.clientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.heading(
                        size: 13,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        height: 16 / 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      booking.serviceName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 10,
                        color: AppColors.textSecondary,
                        height: 13 / 10,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 13,
                      runSpacing: 2,
                      children: [
                        _Meta(
                          icon: AppIcons.calendar,
                          text: Formatters.dateMedium(booking.startAt),
                          style: meta,
                        ),
                        _Meta(
                          icon: AppIcons.clock,
                          text: Formatters.time(booking.startAt),
                          style: meta,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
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

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text, required this.style});

  final String icon;
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: 11, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(text, style: style),
      ],
    );
  }
}
