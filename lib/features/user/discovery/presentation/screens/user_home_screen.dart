import '../../../../../core/utils/text_scale.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_decor.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/mock/mock_backend.dart';
import '../../../../../core/mock/mock_media.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/app_logo.dart';
import '../../../../../core/widgets/state_views.dart';
import '../../../../../core/widgets/tap_target.dart';
import '../../domain/discovery_models.dart';
import '../../domain/discovery_repository.dart';
import '../widgets/location_picker_sheet.dart';
import '../widgets/home_cards.dart';
import '../../../notifications/presentation/user_notification_bell.dart';

/// Redesigned user home screen matching the Figma designer marketplace design.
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

  Future<HomeFeed> _load() =>
      _repository.loadHomeFeed(city: Session.city)..ignore();

  void _retry() => setState(() {
    _feed = _load();
  });

  @override
  void initState() {
    super.initState();
    Session.changes.addListener(_onSessionChanged);
    Services.instance.userAccount.syncLocation();
    // A new account is asked once where to look (live location or a city).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) LocationPrompt.maybeShow(context);
    });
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
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          onRefresh: () async {
            _retry();
            await _feed;
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(bottom: bottomInset + 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Header(),
                const _SearchAndFilterRow(),
                FutureBuilder<HomeFeed>(
                  future: _feed,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const _LoadingState();
                    }
                    if (snapshot.hasError) {
                      return _ErrorState(onRetry: _retry);
                    }
                    // No designers yet still shows the slider, styles and
                    // the fixed sections; only "Designers Near You" says
                    // so (Top Designers and Stores hide while empty).
                    return _Sections(
                      feed: snapshot.requireData,
                      repository: _repository,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Top Header Bar ───────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      // The logo keeps the middle; on narrow phones it shrinks so the city
      // on the left and the bell + avatar on the right always fit.
      child: LayoutBuilder(
        builder: (context, box) {
          const sideNeed = 100.0;
          const logoNatural = 116.0;
          final logoWidth = (box.maxWidth - 2 * sideNeed).clamp(
            0.0,
            logoNatural,
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Left: current location
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ListenableBuilder(
                    listenable: Session.changes,
                    builder: (context, _) => Semantics(
                      button: true,
                      label: 'Change location, current city ${Session.city}',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => showLocationPicker(context),
                        child: MinTapArea(
                          minWidth: 0,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Crosshair while on live location.
                              AppIcon(
                                Session.user?.latitude != null
                                    ? AppIcons.locateFixed
                                    : AppIcons.mapPin,
                                size: 15,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  Session.city.isNotEmpty
                                      ? Session.city
                                      : 'Bengaluru',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body(
                                    size: 13,
                                    weight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 3),
                              const AppIcon(
                                AppIcons.chevronDown,
                                size: 13,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Centre: logo
              SizedBox(
                width: logoWidth,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AppLogo.inline(
                    subtitle: 'Designer Marketplace',
                    centered: true,
                  ),
                ),
              ),

              // Right: Notification Bell & User Avatar
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const UserNotificationBell(outlined: false),
                      Semantics(
                        button: true,
                        label: 'My profile',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => context.go(AppRoutes.profile),
                          child: MinTapArea(
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.secondaryFill,
                                  width: 1.5,
                                ),
                              ),
                              padding: const EdgeInsets.all(1.5),
                              child: ClipOval(
                                child: AppImage(
                                  Session.avatarUrl ??
                                      (MockBackend.sampleData
                                          ? MockMedia.customerAvatar
                                          : null),
                                  fit: BoxFit.cover,
                                  semanticLabel: 'User avatar',
                                ),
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
          );
        },
      ),
    );
  }
}

// ── Search & Filter Row ──────────────────────────────────────────────────────

class _SearchAndFilterRow extends StatelessWidget {
  const _SearchAndFilterRow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
      child: Row(
        children: [
          // Search box
          Expanded(
            child: Semantics(
              button: true,
              label: 'Search designers, styles, or stores',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => context.push(AppRoutes.search),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: AppDecor.cardShadows,
                  ),
                  child: Row(
                    children: [
                      const AppIcon(
                        AppIcons.search,
                        size: 18,
                        color: AppColors.textHint,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Find designers, styles, or stores...',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 13,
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
          const SizedBox(width: 10),
          // Filter button
          Semantics(
            button: true,
            label: 'Search filters',
            child: GestureDetector(
              onTap: () => context.push(AppRoutes.search),
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const AppIcon(
                  AppIcons.slidersHorizontal,
                  size: 20,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Sections (Feed Data Loaded) ──────────────────────────────────────────────

class _Sections extends StatelessWidget {
  const _Sections({required this.feed, required this.repository});

  final HomeFeed feed;
  final DiscoveryRepository repository;

  void _openStore(BuildContext context, String designerId) {
    context.push(AppRoutes.designerProfile(designerId));
  }

  @override
  Widget build(BuildContext context) {
    // Top designers from the feed, or mock fallback
    final topDesigners = feed.topDesigners;
    // Nearby designers from the feed
    final nearby = feed.nearbyDesigners;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Hero Carousel Banner: only the admin's slides (Admin → Content
        // → Home slider). No slides → no banner, never sample pictures.
        if (feed.heroSlides.isNotEmpty) ...[
          HeroCarouselBanner(
            slides: feed.heroSlides,
            onExplore: (slide) {
              final style = feed.styleCategories
                  .where((c) => c.id == slide.styleId)
                  .firstOrNull;
              style == null
                  ? context.push(AppRoutes.search)
                  : context.push(AppRoutes.searchResults, extra: style);
            },
          ),
          const SizedBox(height: 24),
        ] else
          const SizedBox(height: 8),

        // 2. Explore by Style: the admin's categories (hidden while the
        // admin has none switched on).
        if (feed.styleCategories.isNotEmpty) ...[
          ExploreByStyleRow(
            categories: feed.styleCategories,
            onSeeAll: () => context.push(AppRoutes.allStyles),
            onStyleSelected: (style) =>
                context.push(AppRoutes.searchResults, extra: style),
          ),
          const SizedBox(height: 24),
        ],

        // 3. Designers Near You: nearest first, within the chosen radius.
        _NearbySection(
          initial: nearby,
          repository: repository,
          onOpen: (id) => _openStore(context, id),
        ),

        // 4. Editorial Curated Banners ("Wedding Edit" & "Festive Finds")
        EditorialBannersRow(
          onWeddingEditTap: () =>
              context.push(AppRoutes.searchResults, extra: 'Bridal'),
          onFestiveFindsTap: () =>
              context.push(AppRoutes.searchResults, extra: 'Festive'),
        ),
        const SizedBox(height: 24),

        // 5. Top Designers Section
        if (topDesigners.isNotEmpty) ...[
          HomeSectionHeader(
            title: 'Top Designers',
            subtitle: 'Most loved designers on Flaunze',
            iconAsset: AppIcons.crown,
            action: 'See all',
            onAction: () => context.push(AppRoutes.search),
          ),
          SizedBox(
            height: 78 + 30 * textGrowth(context),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: topDesigners.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final d = topDesigners[i];
                return TopDesignerAvatar(
                  designer: d,
                  followerCount: d.followerCount,
                  onTap: () => _openStore(context, d.id),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
        ],

        // 6. Explore Collections Row
        ExploreCollectionsRow(
          onSeeAll: () => context.push(AppRoutes.search),
          onCollectionSelected: (col) =>
              context.push(AppRoutes.searchResults, extra: col),
        ),
        const SizedBox(height: 24),

        // 7. Become a Designer on Flaunze Banner
        BecomeDesignerBanner(onJoin: () => context.push(AppRoutes.role)),
        const SizedBox(height: 24),

        // 8. Stores list
        if (feed.stores.isNotEmpty) ...[
          HomeSectionHeader(
            title: 'Stores',
            iconAsset: AppIcons.store,
            action: 'See all',
            onAction: () => context.push(AppRoutes.search),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                for (final (i, s) in feed.stores.indexed) ...[
                  if (i > 0) const SizedBox(height: 12),
                  StoreListCard(
                    store: s,
                    onTap: () => _openStore(context, s.id),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

// ── State Views (Loading, Empty, Error) ───────────────────────────────────────

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h, {double radius = 12}) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: AppColors.imagePlaceholder,
        borderRadius: BorderRadius.circular(radius),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero banner skeleton
          bar(double.infinity, 195, radius: 20),
          const SizedBox(height: 24),
          // Category row skeleton
          bar(140, 18),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            child: Row(
              children: [
                for (var i = 0; i < 5; i++) ...[
                  Column(
                    children: [
                      bar(64, 78, radius: 14),
                      const SizedBox(height: 6),
                      bar(48, 12),
                    ],
                  ),
                  const SizedBox(width: 12),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Store cards skeleton
          bar(160, 18),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            child: Row(
              children: [
                for (var i = 0; i < 2; i++) ...[
                  bar(255, 270, radius: 16),
                  const SizedBox(width: 14),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Designers Near You" with 5 / 10 / 15 km chips. Starts with the feed's
/// list (the largest radius); a chip reloads only this list, nearest
/// first, each card showing how far the store is.
class _NearbySection extends StatefulWidget {
  const _NearbySection({
    required this.initial,
    required this.repository,
    required this.onOpen,
  });

  final List<DesignerSummary> initial;
  final DiscoveryRepository repository;
  final ValueChanged<String> onOpen;

  /// The chips; the feed comes with the largest.
  static const radiiKm = [5, 10, 15];

  @override
  State<_NearbySection> createState() => _NearbySectionState();
}

class _NearbySectionState extends State<_NearbySection> {
  int _radius = _NearbySection.radiiKm.last;
  late List<DesignerSummary> _stores = widget.initial;
  bool _loading = false;
  bool _failed = false;
  int _run = 0;

  @override
  void didUpdateWidget(_NearbySection old) {
    super.didUpdateWidget(old);
    // Home reloaded (pull to refresh, new city): back to the default.
    if (!identical(old.initial, widget.initial)) {
      _run++;
      _radius = _NearbySection.radiiKm.last;
      _stores = widget.initial;
      _loading = false;
      _failed = false;
    }
  }

  Future<void> _select(int km) async {
    if (km == _radius && !_failed) return;
    final run = ++_run;
    setState(() {
      _radius = km;
      _loading = true;
      _failed = false;
    });
    try {
      final stores = await widget.repository.loadNearby(
        city: Session.city,
        radiusKm: km,
      );
      if (!mounted || run != _run) return;
      setState(() {
        _stores = stores;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || run != _run) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final stores = _stores;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          title: 'Designers Near You',
          subtitle: stores.isEmpty
              ? null
              : '${stores.length} within $_radius km, nearest first',
          iconAsset: AppIcons.mapPin,
          onAction: stores.isEmpty
              ? null
              : () => context.push(AppRoutes.search),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final km in _NearbySection.radiiKm)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('$km km'),
                    selected: km == _radius,
                    onSelected: _loading ? null : (_) => _select(km),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_failed)
          ErrorState(
            message: 'Could not load designers near you.',
            onRetry: () => _select(_radius),
          )
        else if (stores.isEmpty)
          _EmptyState(city: Session.city, radiusKm: _radius)
        else
          SizedBox(
            height: 312 + 150 * (textGrowth(context) - 1),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: stores.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, i) {
                final d = stores[i];
                return NearbyDesignerStoreCard(
                  designer: d,
                  onTap: () => widget.onOpen(d.id),
                );
              },
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.city, this.radiusKm});

  final String city;

  /// The chosen radius; a smaller one suggests trying a larger.
  final int? radiusKm;

  @override
  Widget build(BuildContext context) {
    final km = radiusKm;
    return EmptyState(
      icon: AppIcons.mapPin,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 24),
      message: km != null && km < _NearbySection.radiiKm.last
          ? 'No designers within $km km. Try a larger distance.'
          : 'No designers near $city yet.',
      actionLabel: 'Change location',
      onAction: () => showLocationPicker(context),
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
