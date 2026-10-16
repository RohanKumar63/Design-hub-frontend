import '../../../../../core/widgets/state_views.dart';
import '../../../../../core/widgets/tap_target.dart';
import '../../../../../core/utils/text_scale.dart';
import '../../../../../app/di/services.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../auth/presentation/widgets/auth_decorations.dart';
import '../../domain/discovery_models.dart';
import '../../domain/discovery_repository.dart';
import '../widgets/home_cards.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/widgets/notification_bell.dart';

/// User landing page shown after login (Figma 97:275).
class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final DiscoveryRepository? repository;

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  DiscoveryRepository get _repository =>
      widget.repository ?? Services.instance.discovery;

  late Future<HomeFeed> _feed = _load();

  // `ignore`: a reload started outside a frame (the session changed) can
  // fail before the FutureBuilder is listening; it still shows the error.
  Future<HomeFeed> _load() =>
      _repository.loadHomeFeed(city: Session.city)..ignore();

  void _retry() => setState(() {
    _feed = _load();
  });

  @override
  void initState() {
    super.initState();
    // City or position changed (located, edited, turned off): nearby
    // designers and distances are different now.
    Session.changes.addListener(_onSessionChanged);
    // Open on where the customer is now, not where they last were.
    Services.instance.userAccount.syncLocation();
  }

  @override
  void dispose() {
    Session.changes.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted && Session.isSignedIn) _retry();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        children: [
          const Positioned.fill(
            child: LeafDecoration(
              asset: 'assets/icons/leaf_home.svg',
              cx: 360,
              cy: 104,
              width: 163,
              height: 128,
              angleDeg: 13.49,
            ),
          ),
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.only(bottom: bottomInset + 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Header(),
                  const _Welcome(),
                  const _SearchRow(),
                  FutureBuilder<HomeFeed>(
                    future: _feed,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const _LoadingState();
                      }
                      if (snapshot.hasError) {
                        return _ErrorState(onRetry: _retry);
                      }
                      final feed = snapshot.requireData;
                      if (feed.isEmpty) {
                        return _EmptyState(city: Session.city);
                      }
                      return _Sections(feed: feed);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // The customer's current city; opens Location Preferences.
          Flexible(
            child: ListenableBuilder(
              listenable: Session.changes,
              builder: (context, _) => Semantics(
                button: true,
                label: 'Change location, ${Session.city}',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => context.push(AppRoutes.homeLocation),
                  child: MinTapArea(
                    minWidth: 0,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(
                          AppIcons.mapPin,
                          size: 20,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            Session.city,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(
                              size: 15,
                              weight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        AppIcon(
                          AppIcons.chevronDown,
                          size: 14,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          NotificationBell(unreadCount: Session.unreadNotifications),
        ],
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hi ${Session.firstName},',
            style: AppText.heading(
              size: 32,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Discover. Connect. Design.',
            style: AppText.body(size: 15, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Search',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => context.push(AppRoutes.search),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      AppIcon(
                        AppIcons.search,
                        size: 18,
                        color: AppColors.textHint,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Search designers, outfits, styles...',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 14,
                            color: AppColors.textHint,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Semantics(
            button: true,
            label: 'Filters',
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: AppIcon(
                AppIcons.slidersHorizontal,
                size: 20,
                color: AppColors.surface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.action, this.onTap});

  final String title;
  final String action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Wraps under large system text instead of pushing "See all" off.
          Flexible(
            child: Text(
              title,
              style: AppText.heading(
                size: 18,
                weight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: MinTapArea(
              minWidth: 0,
              child: Row(
                children: [
                  Text(
                    action,
                    style: AppText.body(
                      size: 13,
                      weight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  AppIcon(
                    AppIcons.chevronRight,
                    size: 14,
                    color: AppColors.secondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Sections extends StatelessWidget {
  const _Sections({required this.feed});

  final HomeFeed feed;

  void _open(BuildContext context, String designerId) =>
      context.push(AppRoutes.designerProfile(designerId));

  @override
  Widget build(BuildContext context) {
    // Caption lines under the pictures grow with the system text size.
    final grow = textGrowth(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (feed.reels.isNotEmpty) ...[
          _SectionHeader(
            title: 'Reels for You',
            action: 'See all',
            onTap: () => context.go(AppRoutes.reels),
          ),
          SizedBox(
            height: 150 + 40 * grow,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: feed.reels.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) => ReelPreviewCard(
                reel: feed.reels[i],
                // Reels tab, starting at this reel.
                onTap: () => context.go(AppRoutes.reelsAt(feed.reels[i].id)),
              ),
            ),
          ),
        ],
        if (feed.topDesigners.isNotEmpty) ...[
          const SizedBox(height: 20),
          const _SectionHeader(title: 'Top Designers', action: 'See all'),
          SizedBox(
            height: 240 + 90 * grow,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: feed.topDesigners.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (_, i) => TopDesignerCard(
                designer: feed.topDesigners[i],
                onTap: () => _open(context, feed.topDesigners[i].id),
              ),
            ),
          ),
        ],
        if (feed.nearbyDesigners.isNotEmpty) ...[
          const SizedBox(height: 8),
          const _SectionHeader(title: 'Nearby Designers', action: 'View all'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                for (final designer in feed.nearbyDesigners) ...[
                  NearbyDesignerCard(
                    designer: designer,
                    onTap: () => _open(context, designer.id),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ] else
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
            child: Text(
              'No designers near ${Session.city} yet.',
              style: AppText.body(
                size: 14,
                color: AppColors.textHint,
                height: 1.4,
              ),
            ),
          ),
      ],
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: AppColors.imagePlaceholder,
        borderRadius: BorderRadius.circular(12),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(140, 18),
          const SizedBox(height: 12),
          // Runs off the edge like the real reel row; never overflows.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            child: Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  bar(100, 150),
                  const SizedBox(width: 12),
                ],
              ],
            ),
          ),
          const SizedBox(height: 28),
          bar(140, 18),
          const SizedBox(height: 12),
          bar(190, 240),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.city});

  final String city;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: AppIcons.mapPin,
      message: 'No designers near $city yet.',
      actionLabel: 'Change location',
      onAction: () => context.push(AppRoutes.homeLocation),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ErrorState(
      message: 'Could not load designers near you.',
      onRetry: onRetry,
    );
  }
}
