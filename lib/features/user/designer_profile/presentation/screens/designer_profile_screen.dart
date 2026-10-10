import '../../../../../app/di/services.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/designer_profile.dart';
import '../../domain/designer_repository.dart';
import '../../../following/presentation/follow_store.dart';
import '../widgets/profile_header.dart';
import '../widgets/posts_tab.dart';
import '../widgets/reels_tab.dart';
import '../widgets/service_detail_dialog.dart';
import '../widgets/store_tab.dart';

/// Designer store page with Store / Post / Reels tabs
/// (Figma 179:1417 Store, 182:2225 Reels). Pushed inside the Home tab.
class DesignerProfileScreen extends StatefulWidget {
  const DesignerProfileScreen({
    super.key,
    required this.designerId,
    this.initialTab = DesignerTab.store,
    this.repository,
    this.followStore,
  });

  final String designerId;
  final DesignerTab initialTab;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerRepository? repository;

  /// `null` = the app-wide store from [Services].
  final FollowStore? followStore;

  @override
  State<DesignerProfileScreen> createState() => _DesignerProfileScreenState();
}

class _DesignerProfileScreenState extends State<DesignerProfileScreen> {
  DesignerRepository get _repository =>
      widget.repository ?? Services.instance.designers;

  FollowStore get _follows =>
      widget.followStore ?? Services.instance.followStore;

  late Future<DesignerProfile> _profile = _load();
  late DesignerTab _tab = widget.initialTab;
  String? _reelFilter;
  // TODO(confirm): persist the wishlist via a favourites repository.
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _follows.ensureLoaded().ignore();
  }

  @override
  void didUpdateWidget(DesignerProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The router can reuse this page for another designer.
    if (oldWidget.designerId != widget.designerId) {
      _profile = _load();
      _tab = widget.initialTab;
      _reelFilter = null;
    }
  }

  Future<void> _toggleFollow() async {
    final ok = await _follows.toggle(widget.designerId);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not update. Try again.')),
        );
    }
  }

  /// Player with only this designer's reels, starting at [reel]. It comes
  /// back with 'post' when the user picks its Posts tab.
  Future<void> _openReel(DesignerReel reel) async {
    final result = await context.push<String>(
      AppRoutes.designerReels(widget.designerId, startReelId: reel.id),
    );
    if (result == 'post' && mounted) setState(() => _tab = DesignerTab.post);
  }

  Future<DesignerProfile> _load() => _repository.loadProfile(widget.designerId);

  void _retry() => setState(() {
    _profile = _load();
  });

  void _comingSoon(String what) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$what coming soon')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.springWood,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ProfileTopBar(
              saved: _saved,
              onBack: () =>
                  context.canPop() ? context.pop() : context.go(AppRoutes.home),
              onSave: () => setState(() => _saved = !_saved),
              // TODO(confirm): share sheet / deep link.
              onShare: () => _comingSoon('Sharing'),
            ),
            Expanded(
              child: FutureBuilder<DesignerProfile>(
                future: _profile,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const _LoadingState();
                  }
                  if (snapshot.hasError) {
                    return snapshot.error is DesignerNotFoundException
                        ? const _NotFoundState()
                        : _ErrorState(onRetry: _retry);
                  }
                  final profile = snapshot.requireData;
                  // Rebuilds only the page when the follow state changes.
                  return ListenableBuilder(
                    listenable: _follows,
                    builder: (context, _) => _Body(
                      profile: profile,
                      tab: _tab,
                      reelFilter: _reelFilter,
                      following: _follows.isFollowing(profile.id),
                      onTab: (t) => setState(() => _tab = t),
                      onReelFilter: (f) => setState(() => _reelFilter = f),
                      onFollow: _toggleFollow,
                      onReel: _openReel,
                      onComingSoon: _comingSoon,
                    ),
                  );
                },
              ),
            ),
            ProfileFooter(
              withDirections: _tab == DesignerTab.store,
              // TODO(confirm): open maps with the store address.
              onDirections: () => _comingSoon('Directions'),
              onBook: () =>
                  context.push(AppRoutes.bookAppointment(widget.designerId)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.profile,
    required this.tab,
    required this.reelFilter,
    required this.following,
    required this.onTab,
    required this.onReelFilter,
    required this.onFollow,
    required this.onReel,
    required this.onComingSoon,
  });

  final DesignerProfile profile;
  final DesignerTab tab;
  final String? reelFilter;
  final bool following;
  final ValueChanged<DesignerTab> onTab;
  final ValueChanged<String?> onReelFilter;
  final VoidCallback onFollow;
  final ValueChanged<DesignerReel> onReel;
  final ValueChanged<String> onComingSoon;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final isStore = tab == DesignerTab.store;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner and specialities only appear on the Store tab (Figma).
          if (isStore)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AppImage(
                  p.bannerUrl,
                  height: 136,
                  width: double.infinity,
                  semanticLabel: '${p.name} storefront',
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, isStore ? 14 : 4, 16, 0),
            child: ProfileHeader(
              profile: p,
              following: following,
              onFollow: onFollow,
            ),
          ),
          if (isStore && p.categories.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: ProfileCategories(categories: p.categories),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            child: ProfileTabs(current: tab, onTap: onTab),
          ),
          switch (tab) {
            DesignerTab.store => StoreTab(
              profile: p,
              onViewAll: (section) => switch (section) {
                'Portfolio' => context.push(AppRoutes.portfolio(p.id)),
                'Our Services' => context.push(
                  AppRoutes.storeServiceList(
                    GoRouterState.of(context).uri.path,
                  ),
                ),
                _ => onComingSoon(section),
              },
              onService: (s) => showServiceDetail(
                context,
                service: s,
                onBook: () => context.push(
                  AppRoutes.bookAppointment(p.id, serviceId: s.id),
                ),
              ),
              onPortfolio: (item) {
                final collection = item.collectionId;
                if (collection == null) return onComingSoon(item.title);
                // Portfolio page first, so closing the gallery lands on it.
                context.push(AppRoutes.portfolio(p.id));
                context.push(AppRoutes.portfolioCollection(p.id, collection));
              },
            ),
            // The designer's feed posts.
            DesignerTab.post => PostsTab(
              designerId: p.id,
              onPost: (post) => context.push(
                AppRoutes.designerPosts(p.id, startPostId: post.id),
              ),
            ),
            DesignerTab.reels => ReelsTab(
              profile: p,
              filter: reelFilter,
              onFilter: onReelFilter,
              onReel: onReel,
            ),
          },
        ],
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    Widget bar(double? w, double h, [double r = 12]) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: const Color(0xFFE9E2D8),
        borderRadius: BorderRadius.circular(r),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(double.infinity, 136, 14),
          const SizedBox(height: 14),
          Row(
            children: [
              bar(64, 64, 32),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(160, 20),
                  const SizedBox(height: 8),
                  bar(110, 14),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          bar(double.infinity, 44),
        ],
      ),
    );
  }
}

class _NotFoundState extends StatelessWidget {
  const _NotFoundState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        'This designer is no longer available.',
        textAlign: TextAlign.center,
        style: AppText.body(size: 14, color: AppColors.taupe),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Text(
            'Something went wrong.',
            style: AppText.body(size: 14, color: AppColors.taupe),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'Retry',
              style: AppText.body(
                size: 14,
                weight: FontWeight.w600,
                color: AppColors.goldBright,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
