import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_decor.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/api_config.dart';
import '../../../../../core/config/app_features.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/utils/text_scale.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/app_logo.dart';
import '../../../../../core/widgets/app_surfaces.dart';
import '../../../../../core/widgets/hide_on_scroll.dart';
import '../../../../../core/widgets/responsive.dart';
import '../../../../../core/widgets/tap_target.dart';
import '../../../bookings/domain/designer_booking.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../domain/designer_dashboard.dart';

/// DESIGNER home tab: greeting + Store Status, stats, Quick Actions, promo
/// carousel, upcoming bookings, Total Bookings and a growth tip.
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

  late Future<DesignerDashboard> _data = _load();

  void _retry() => setState(() => _data = _load());

  /// A store that is not set up yet (or whose publish failed) goes back
  /// to store setup instead of showing an empty or failing dashboard.
  Future<DesignerDashboard> _load() =>
      _repository.loadDashboard().catchError((Object e) {
        if (e is StoreNotSetUpException) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) context.go(AppRoutes.storeBasicInfo);
          });
        }
        throw e;
      });

  /// Opens a Create Post / Reel editor; on success refreshes the counts.
  Future<void> _create(String route, String done) async {
    final result = await context.push<Object?>(route);
    if (result == null || !mounted) return;
    _retry();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(done)));
  }

  void _quickAction(_QuickAction a) => switch (a) {
    _QuickAction.createPost => _create(
      AppRoutes.designerPostNew,
      'Post published',
    ),
    _QuickAction.createReel => _create(
      AppRoutes.designerReelNew,
      'Reel posted',
    ),
    _QuickAction.manageStore => context.go(AppRoutes.designerServices),
    _QuickAction.myAvailability => context.push(AppRoutes.designerAvailability),
    _QuickAction.viewAnalytics => context.push(AppRoutes.designerAnalytics),
  };

  void _promoAction(DashboardAction a) => switch (a) {
    DashboardAction.createPost => _quickAction(_QuickAction.createPost),
    DashboardAction.createReel => _quickAction(_QuickAction.createReel),
    DashboardAction.availability => context.push(
      AppRoutes.designerAvailability,
    ),
    DashboardAction.services => context.go(AppRoutes.designerServices),
    DashboardAction.portfolio => context.go(AppRoutes.designerPortfolio),
    DashboardAction.bookings => context.go(AppRoutes.designerBookings),
    DashboardAction.tips => context.push(AppRoutes.designerSupport),
  };

  /// "See All" next to Quick Actions: every shortcut in one sheet.
  Future<void> _allActions() async {
    final booking = AppFeatures.instance.booking;
    final more = [
      for (final a in _QuickAction.shown)
        (a.icon, a.label, () => _quickAction(a)),
      if (booking)
        (
          AppIcons.calendarCheck,
          'Manage Bookings',
          () => context.go(AppRoutes.designerBookings),
        ),
      if (ApiConfig.useMockData)
        (
          AppIcons.star,
          'Reviews',
          () => context.push(AppRoutes.designerReviews),
        ),
      (
        AppIcons.badgePercent,
        'Store Coupons',
        () => context.push(AppRoutes.designerCoupons),
      ),
      (
        AppIcons.scanLine,
        'Redeem Coupon',
        () => context.push(AppRoutes.designerCouponRedeem),
      ),
      (
        AppIcons.mapPin,
        'Store Location',
        () => context.push(AppRoutes.designerStoreLocation),
      ),
    ];
    await showModalBottomSheet<void>(
      context: context,
      // Above the designer bottom bar, and scrolls when the list is taller
      // than the space (small phones, large text).
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 10, bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                child: Text(
                  'All Actions',
                  style: AppText.heading(
                    size: 20,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              for (final (icon, label, onTap) in more)
                ListTile(
                  leading: AppIcon(icon, size: 22, color: AppColors.primary),
                  title: Text(
                    label,
                    style: AppText.body(
                      size: 15,
                      weight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(sheet).pop();
                    onTap();
                  },
                ),
            ],
          ),
        ),
      ),
    );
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
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                showCountBadge: false,
                avatarSize: 42,
              ),
            ),
            Expanded(
              child: ResponsiveCenter(
                maxWidth: 960,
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
                    if (snapshot.connectionState != ConnectionState.done ||
                        snapshot.error is StoreNotSetUpException) {
                      body = const DesignerLoading();
                    } else if (snapshot.hasError) {
                      body = DesignerMessage(
                        text: 'Could not load your dashboard.',
                        actionLabel: 'Retry',
                        onAction: _retry,
                      );
                    } else {
                      // Booking sections follow the booking switch.
                      body = BookingFeature(
                        builder: (context, _) => _Content(
                          data: snapshot.requireData,
                          onStore: () => context.push(AppRoutes.designerStore),
                          onAction: _quickAction,
                          onAllActions: _allActions,
                          onPromo: _promoAction,
                          onPosts: () => context.push(
                            '${AppRoutes.designerStore}?tab=post',
                          ),
                          onReels: () =>
                              context.push(AppRoutes.designerReelsManage),
                          onViewAll: () =>
                              context.go(AppRoutes.designerBookings),
                          onBooking: (b) =>
                              context.push(AppRoutes.designerHomeBooking(b.id)),
                        ),
                      );
                    }
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        20,
                        0,
                        20,
                        designerNavClearance(context),
                      ),
                      children: [body],
                    );
                  },
                ),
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
  myAvailability('My\nAvailability', 'My Availability', AppIcons.calendarDays),
  viewAnalytics('View\nAnalytics', 'View Analytics', AppIcons.chartColumn);

  const _QuickAction(this.tileLabel, this.label, this.icon);

  final String tileLabel;
  final String label;
  final String icon;

  /// The actions to show: My Availability requires booking; View Analytics
  /// is hidden in production until its backend endpoint is connected.
  static List<_QuickAction> get shown => [
    for (final a in values)
      if ((a != myAvailability || AppFeatures.instance.booking) &&
          (a != viewAnalytics || ApiConfig.useMockData))
        a,
  ];
}

class _Content extends StatelessWidget {
  const _Content({
    required this.data,
    required this.onStore,
    required this.onAction,
    required this.onAllActions,
    required this.onPromo,
    required this.onPosts,
    required this.onReels,
    required this.onViewAll,
    required this.onBooking,
  });

  final DesignerDashboard data;

  /// Store Status card: the designer's own store page.
  final VoidCallback onStore;
  final ValueChanged<_QuickAction> onAction;
  final VoidCallback onAllActions;
  final ValueChanged<DashboardAction> onPromo;

  /// Opens the designer's own posts (store Post tab).
  final VoidCallback onPosts;

  /// Opens the designer's reels to manage.
  final VoidCallback onReels;
  final VoidCallback onViewAll;
  final ValueChanged<DesignerBooking> onBooking;

  @override
  Widget build(BuildContext context) {
    final booking = AppFeatures.instance.booking;
    final bookings = data.upcomingBookings;
    // Slides / tips that lead to availability or bookings need booking on.
    bool shown(DashboardAction a) =>
        booking ||
        (a != DashboardAction.availability && a != DashboardAction.bookings);
    final tip = data.tip != null && shown(data.tip!.action) ? data.tip : null;
    final trend = booking ? data.trend : null;
    final promos = [
      for (final p in data.promos)
        if (shown(p.action)) p,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        _Greeting(store: data.store, onStore: onStore),
        const SizedBox(height: 18),
        _StatsRow(stats: data.stats, onPosts: onPosts, onReels: onReels),
        const SizedBox(height: 20),
        _SectionHeader(
          title: 'Quick Actions',
          action: 'See All',
          onAction: onAllActions,
        ),
        const SizedBox(height: 4),
        _QuickActions(onTap: onAction),
        if (promos.isNotEmpty) ...[
          const SizedBox(height: 22),
          _PromoCarousel(promos: promos, onAction: onPromo),
        ],
        if (booking) ...[
          const SizedBox(height: 22),
          _SectionHeader(
            title: 'Upcoming Bookings',
            action: bookings.isEmpty ? null : 'View All',
            onAction: onViewAll,
          ),
          const SizedBox(height: 4),
          if (bookings.isEmpty)
            DesignerMessage(
              text: 'No upcoming bookings yet.',
              actionLabel: 'Set your availability',
              onAction: () => context.push(AppRoutes.designerAvailability),
            )
          else
            for (final b in bookings) ...[
              _BookingTile(booking: b, onTap: () => onBooking(b)),
              const SizedBox(height: 8),
            ],
        ] else
          const SizedBox(height: 10),
        if (trend != null) ...[
          const SizedBox(height: 6),
          _TotalBookings(trend: trend),
        ],
        if (tip != null) ...[
          const SizedBox(height: 16),
          _TipCard(tip: tip, onTap: () => onPromo(tip.action)),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

// ── Greeting + Store Status ─────────────────────────────────────────────────

class _Greeting extends StatelessWidget {
  const _Greeting({required this.store, required this.onStore});

  final StoreOverview store;
  final VoidCallback onStore;

  @override
  Widget build(BuildContext context) {
    final name = store.ownerFirstName;
    final hello = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name.isEmpty ? 'Hi,' : 'Hi $name,',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.heading(
            size: 30,
            weight: FontWeight.w700,
            color: AppColors.textPrimary,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          "Let's create something beautiful today!",
          style: AppText.body(size: 13, color: AppColors.textSecondary),
        ),
      ],
    );
    final status = _StoreStatus(onTap: onStore);
    // Side by side when there is room; stacked on small phones / big text.
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < 330 * textGrowth(context)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [hello, const SizedBox(height: 12), status],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: hello),
            const SizedBox(width: 10),
            status,
          ],
        );
      },
    );
  }
}

/// Store Status card. A designer only reaches the dashboard once the admin
/// has approved them (the login refuses pending accounts), so there is no
/// "Pending review" state here.
class _StoreStatus extends StatelessWidget {
  const _StoreStatus({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const status = 'Verified';
    return Semantics(
      button: true,
      label: 'Store Status: $status. View store',
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        elevation: 2,
        shadowColor: AppColors.cardShadow,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.secondaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: const AppIcon(
                    AppIcons.crown,
                    size: 18,
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Store Status',
                      style: AppText.body(
                        size: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      status,
                      style: AppText.body(
                        size: 14,
                        weight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 6),
                const AppIcon(
                  AppIcons.chevronRight,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Section header ──────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action, this.onAction});

  final String title;

  /// `null` hides the link.
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.heading(
              size: 22,
              weight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (action != null)
          Semantics(
            button: true,
            label: '$action $title',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onAction,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                height: kMinTapTarget,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      action,
                      style: AppText.body(
                        size: 13,
                        weight: FontWeight.w600,
                        color: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const AppIcon(
                      AppIcons.arrowRight,
                      size: 16,
                      color: AppColors.secondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ── Stats ───────────────────────────────────────────────────────────────────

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
    // Posts and Reels open their pages; views / followers have no page yet.
    final tiles = [
      (AppIcons.image, stats.posts, 'Posts', onPosts),
      (AppIcons.circlePlay, stats.reels, 'Reels', onReels),
      (AppIcons.eye, stats.totalViews, 'Views', null),
      (AppIcons.users, stats.followers, 'Followers', null),
    ];
    // One card, four columns split by hairlines.
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < tiles.length; i++) ...[
              if (i > 0)
                const VerticalDivider(width: 1, indent: 14, endIndent: 14),
              Expanded(
                child: Semantics(
                  button: tiles[i].$4 != null,
                  child: InkWell(
                    onTap: tiles[i].$4,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 2,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AppIcon(
                            tiles[i].$1,
                            size: 20,
                            color: AppColors.secondary,
                          ),
                          const SizedBox(height: 8),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              Formatters.compactCount(tiles[i].$2),
                              maxLines: 1,
                              style: AppText.heading(
                                size: 20,
                                weight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tiles[i].$3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(
                              size: 11,
                              weight: FontWeight.w500,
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
      ),
    );
  }
}

// ── Quick actions ───────────────────────────────────────────────────────────

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onTap});

  final ValueChanged<_QuickAction> onTap;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, a) in _QuickAction.shown.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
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
    return Semantics(
      button: true,
      label: action.label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: primary
            ? BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(16),
              )
            : AppDecor.card(),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              constraints: const BoxConstraints(minHeight: 96),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: primary
                          ? AppColors.onScrimLine
                          : AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: AppIcon(action.icon, size: 18, color: fg),
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      action.tileLabel,
                      textAlign: TextAlign.center,
                      style: AppText.body(
                        size: 11,
                        weight: FontWeight.w600,
                        color: primary ? fg : AppColors.textPrimary,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Promo carousel ──────────────────────────────────────────────────────────

class _PromoCarousel extends StatefulWidget {
  const _PromoCarousel({required this.promos, required this.onAction});

  final List<DashboardPromo> promos;
  final ValueChanged<DashboardAction> onAction;

  @override
  State<_PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<_PromoCarousel> {
  final _controller = PageController();
  int _page = 0;
  Timer? _timer;

  /// Next slide every 5 s (like the customer Home slider), looping back to
  /// the first; a swipe by hand restarts the wait.
  static const autoPlayEvery = Duration(seconds: 5);

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  @override
  void didUpdateWidget(_PromoCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.promos.length != widget.promos.length) _restartTimer();
  }

  void _restartTimer() {
    _timer?.cancel();
    if (widget.promos.length < 2) return;
    _timer = Timer.periodic(autoPlayEvery, (_) {
      if (!mounted || !_controller.hasClients) return;
      final next = (_page + 1) % widget.promos.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final promos = widget.promos;
    return SizedBox(
      // Title (2 lines) + text (2 lines) + 48 px button, with room to spare.
      height: 206 + 90 * (textGrowth(context) - 1),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // A swipe by hand (drag start) restarts the auto-play wait.
            NotificationListener<ScrollStartNotification>(
              onNotification: (n) {
                if (n.dragDetails != null) _restartTimer();
                return false;
              },
              child: PageView.builder(
                controller: _controller,
                itemCount: promos.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => _PromoSlide(
                  promo: promos[i],
                  onTap: () => widget.onAction(promos[i].action),
                ),
              ),
            ),
            if (promos.length > 1)
              Positioned(
                right: 16,
                bottom: 14,
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      for (var i = 0; i < promos.length; i++)
                        Container(
                          width: 9,
                          height: 9,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == _page
                                ? AppColors.surface
                                : Colors.transparent,
                            border: Border.all(
                              color: AppColors.surface,
                              width: 1.5,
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

class _PromoSlide extends StatelessWidget {
  const _PromoSlide({required this.promo, required this.onTap});

  final DashboardPromo promo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceVariant,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Photo on the right, faded into the cream text side.
          Align(
            alignment: Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.52,
              heightFactor: 1,
              child: AppImage(promo.imageUrl, fit: BoxFit.cover),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.surfaceVariant,
                  AppColors.surfaceVariant,
                  AppColors.surfaceVariant.withValues(alpha: 0),
                ],
                stops: const [0, 0.45, 0.7],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: 0.66,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    promo.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.heading(
                      size: 20,
                      weight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    promo.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      size: 11,
                      color: AppColors.textBody,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _GoldPill(label: promo.buttonLabel, onTap: onTap),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gold rounded button used on the promo and tip cards (48 px tap area).
class _GoldPill extends StatelessWidget {
  const _GoldPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: MinTapArea(
          minWidth: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.secondaryLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      size: 12,
                      weight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const AppIcon(
                  AppIcons.arrowRight,
                  size: 14,
                  color: AppColors.primaryDark,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Upcoming bookings ───────────────────────────────────────────────────────

class _BookingTile extends StatelessWidget {
  const _BookingTile({required this.booking, required this.onTap});

  final DesignerBooking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final meta = AppText.body(size: 11, color: AppColors.textSecondary);
    return AppCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AppImage(booking.thumbnailUrl, width: 64, height: 64),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          booking.clientName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.heading(
                            size: 15,
                            weight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    booking.serviceName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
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
                      _Meta(
                        icon: AppIcons.mapPin,
                        text: booking.mode == BookingMode.online
                            ? 'Online'
                            : booking.mode.label,
                        style: meta,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const AppIcon(
              AppIcons.chevronRight,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ],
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
        AppIcon(icon, size: 12, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(text, style: style),
      ],
    );
  }
}

// ── Total bookings ──────────────────────────────────────────────────────────

class _TotalBookings extends StatelessWidget {
  const _TotalBookings({required this.trend});

  final BookingTrend trend;

  @override
  Widget build(BuildContext context) {
    final change = trend.changePercent;
    final up = (change ?? 0) >= 0;
    final bars = trend.recentMonths;
    final peak = bars.fold<int>(1, (m, v) => v > m ? v : m);
    return Semantics(
      container: true,
      label:
          'Total bookings this month: ${trend.thisMonth}'
          '${change == null ? '' : ', ${up ? 'up' : 'down'} ${change.abs()}% on last month'}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: const AppIcon(
                AppIcons.calendarDays,
                size: 22,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Bookings',
                    style: AppText.body(
                      size: 14,
                      weight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${trend.thisMonth}',
                    style: AppText.heading(
                      size: 30,
                      weight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    'This Month',
                    style: AppText.body(
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (change != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (up)
                        const AppIcon(
                          AppIcons.trendingUp,
                          size: 16,
                          color: AppColors.success,
                        ),
                      const SizedBox(width: 4),
                      Text(
                        '${up ? '' : '−'}${change.abs()}%',
                        style: AppText.body(
                          size: 14,
                          weight: FontWeight.w600,
                          color: up ? AppColors.success : AppColors.error,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                // Mini bar chart, oldest month first; this month in gold.
                SizedBox(
                  height: 48,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < bars.length; i++)
                        Container(
                          width: 6,
                          height: 6 + 42 * bars[i] / peak,
                          margin: const EdgeInsets.only(left: 5),
                          decoration: BoxDecoration(
                            color: i == bars.length - 1
                                ? AppColors.secondaryFill
                                : AppColors.primary,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Grow your brand ─────────────────────────────────────────────────────────

class _TipCard extends StatelessWidget {
  const _TipCard({required this.tip, required this.onTap});

  final DashboardPromo tip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        color: AppColors.primary,
        constraints: const BoxConstraints(minHeight: 160),
        child: Stack(
          children: [
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.42,
                  heightFactor: 1,
                  child: AppImage(tip.imageUrl, fit: BoxFit.cover),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary,
                      AppColors.primary,
                      AppColors.primary.withValues(alpha: 0),
                    ],
                    stops: const [0, 0.55, 0.8],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
              child: FractionallySizedBox(
                widthFactor: 0.66,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tip.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.heading(
                        size: 19,
                        weight: FontWeight.w700,
                        color: AppColors.onPrimary,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tip.subtitle,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 11,
                        color: AppColors.onScrimMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _GoldPill(label: tip.buttonLabel, onTap: onTap),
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
