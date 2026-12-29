import '../../../../../core/utils/share_launcher.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/app_features.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/state/data_refresh.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../designer/content/domain/content_models.dart';
import '../../../../designer/content/presentation/screens/my_reels_screen.dart'
    show CreateContentButton;
import '../../../../designer/content/presentation/screens/post_editor_screen.dart'
    show EditorResult;
import '../../../../designer/content/presentation/widgets/content_actions.dart';
import '../../../feed/domain/feed_models.dart';
import '../../domain/designer_profile.dart';
import '../../domain/designer_repository.dart';
import '../../../following/presentation/follow_store.dart';
import '../widgets/profile_header.dart';
import '../widgets/posts_tab.dart';
import '../widgets/reels_tab.dart';
import '../widgets/service_detail_dialog.dart';
import '../widgets/store_tab.dart';
import '../../../wishlist/presentation/wishlist_heart.dart';
import '../../../auth/presentation/require_account.dart';
import '../../../../reporting/domain/content_report.dart';
import '../../../../reporting/presentation/block_store.dart';
import '../../../../reporting/presentation/report_sheet.dart';

/// Designer store page with Store / Posts / Reels tabs: full-width banner
/// with floating Back, Share and "..." buttons, header, tabs, tab content and
/// a sticky Book Appointment footer.
///
/// One page for both roles ([viewer]): customers follow, book and open
/// services; the owner (designer side, `MyStoreScreen`) instead gets
/// Edit Profile, "…" menus on posts and reels, and Create buttons.
class DesignerProfileScreen extends StatefulWidget {
  const DesignerProfileScreen({
    super.key,
    required this.designerId,
    this.initialTab = DesignerTab.store,
    this.viewer = StoreViewer.customer,
    this.repository,
    this.followStore,
  });

  final String designerId;
  final DesignerTab initialTab;
  final StoreViewer viewer;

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

  /// Bumped after the owner changes posts, so the Post tab reloads.
  int _postsRevision = 0;

  bool get _isOwner => widget.viewer == StoreViewer.owner;

  /// Saved in the app-wide wishlist (same heart state as every card).
  bool get _saved => Services.instance.wishlist.isSaved(widget.designerId);

  /// The banner has scrolled away: the top buttons get a solid bar and the
  /// status bar dark icons.
  bool _pastBanner = false;

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final past = n.metrics.pixels > kStoreBannerHeight - 40;
    if (past != _pastBanner) setState(() => _pastBanner = past);
    return false;
  }

  /// "More options" menu: wishlist toggle and store blocking.
  Future<void> _more() async {
    final blocked = BlockedStoresStore.instance.isBlocked(widget.designerId);
    final storeName = _loaded?.name ?? 'this store';
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: AppIcon(
                  _saved ? AppIcons.heartFilled : AppIcons.heart,
                  size: 22,
                  color: _saved ? AppColors.like : AppColors.textPrimary,
                ),
                title: Text(
                  _saved ? 'Remove from wishlist' : 'Save to wishlist',
                  style: AppText.body(
                    size: 15,
                    weight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                onTap: () => Navigator.of(sheet).pop('wishlist'),
              ),
              ListTile(
                leading: const AppIcon(
                  AppIcons.flag,
                  size: 22,
                  color: AppColors.error,
                ),
                title: Text(
                  'Report store',
                  style: AppText.body(
                    size: 15,
                    weight: FontWeight.w500,
                    color: AppColors.error,
                  ),
                ),
                onTap: () => Navigator.of(sheet).pop('report'),
              ),
              ListTile(
                leading: AppIcon(
                  AppIcons.userX,
                  size: 22,
                  color: blocked ? AppColors.textPrimary : AppColors.error,
                ),
                title: Text(
                  blocked ? 'Unblock store' : 'Block store',
                  style: AppText.body(
                    size: 15,
                    weight: FontWeight.w500,
                    color: blocked ? AppColors.textPrimary : AppColors.error,
                  ),
                ),
                onTap: () => Navigator.of(sheet).pop('block'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'wishlist') {
      await toggleWishlist(context, widget.designerId, announce: true);
    } else if (action == 'report') {
      await showReportContentSheet(
        context,
        designerId: widget.designerId,
        postId: widget.designerId,
        contentType: ReportContentType.store,
      );
    } else if (action == 'block') {
      if (blocked) {
        await BlockedStoresStore.instance.unblock(widget.designerId);
        if (mounted) _toast('$storeName unblocked.');
      } else {
        await confirmAndBlockDesigner(
          context,
          designerId: widget.designerId,
          designerName: storeName,
        );
      }
    }
  }

  bool _listeningRefresh = false;

  @override
  void initState() {
    super.initState();
    _follows.ensureLoaded().ignore();
    Services.instance.wishlist.ensureLoaded().ignore();
    if (_isOwner) {
      _listeningRefresh = true;
      DataRefresh.instance.addListener(_onDataRefresh);
    }
  }

  void _onDataRefresh() {
    if (mounted) _refresh();
  }

  @override
  void dispose() {
    if (_listeningRefresh) {
      DataRefresh.instance.removeListener(_onDataRefresh);
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(DesignerProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The router can reuse this page for another designer.
    if (oldWidget.designerId != widget.designerId) {
      _profile = _load();
      _tab = widget.initialTab;
    }
  }

  Future<void> _toggleFollow() async {
    if (!await requireAccount(context, reason: 'follow designers')) return;
    final ok = await _follows.toggle(widget.designerId);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(_follows.lastError ?? 'Could not update. Try again.'),
          ),
        );
    }
  }

  /// Player with only this designer's reels, starting at [reel]. The owner
  /// gets their own player (it can delete), so the page reloads afterwards.
  Future<void> _openReel(DesignerReel reel) async {
    await context.push<void>(
      _isOwner
          ? AppRoutes.myReels(startReelId: reel.id)
          : AppRoutes.designerReels(widget.designerId, startReelId: reel.id),
    );
    if (!mounted) return;
    if (_isOwner) _refresh();
  }

  // ---- Owner tools ----

  /// Reloads the header counts, reels and the Post tab.
  void _refresh() => setState(() {
    _profile = _load();
    _postsRevision++;
  });

  Future<void> _managePost(FeedPost post) async {
    final changed = await manageContent(
      context,
      kind: ContentKind.post,
      item: ContentSummary(
        id: post.id,
        title: post.title,
        coverUrl: post.mediaUrls.firstOrNull,
        createdAt: post.createdAt,
        isPinned: post.isPinned,
      ),
    );
    if (changed && mounted) _refresh();
  }

  Future<void> _manageReel(DesignerReel reel) async {
    final changed = await manageContent(
      context,
      kind: ContentKind.reel,
      item: ContentSummary(
        id: reel.id,
        title: reel.title,
        coverUrl: reel.posterUrl ?? reel.thumbnailUrl,
        createdAt: reel.postedAt ?? DateTime.now(),
        duration: reel.duration,
        isPinned: reel.isPinned,
      ),
    );
    if (changed && mounted) _refresh();
  }

  Future<void> _create(ContentKind kind) async {
    final result = await context.push<EditorResult>(
      kind == ContentKind.post
          ? AppRoutes.designerPostNew
          : AppRoutes.designerReelNew,
    );
    if (result == null || !mounted) return;
    _refresh();
    _toast(kind == ContentKind.post ? 'Post published' : 'Reel posted');
  }

  /// The last loaded profile (for the footer's Get Directions and Share).
  DesignerProfile? _loaded;

  /// Also rebuilds the footer, which shows the distance once it is known.
  Future<DesignerProfile> _load() =>
      _repository.loadProfile(widget.designerId).then((p) {
        if (mounted) {
          _follows.syncStoreState(
            p.id,
            followedByMe: p.followedByMe,
            followerCount: p.followerCount,
          );
          setState(() => _loaded = p);
        }
        return p;
      });

  Future<void> _directions() async {
    final p = _loaded;
    if (p == null) return;
    final ok = await Services.instance.maps.directions(p.place);
    if (!ok && mounted) _toast('Could not open Google Maps.');
  }

  Future<void> _shareStore() async {
    final p = _loaded;
    if (p == null) return;
    final ok = await Services.instance.share.shareText(
      '${p.name} on Flaunze — ${p.area}\n${ShareLinks.store(p.id)}',
      subject: p.name,
    );
    if (!ok && mounted) _toast('Could not open the share sheet.');
  }

  void _retry() => setState(() {
    _profile = _load();
  });

  Future<void> _openLink(StoreSocialLink link) async {
    final ok = await Services.instance.links.open(link.url);
    if (!ok && mounted) _toast('Could not open ${link.network.label}.');
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _footer() {
    if (!_isOwner) {
      // Book Appointment only while booking is switched on; without it
      // the Store tab keeps Get Directions and the other tabs have none.
      return BookingFeature(
        builder: (context, booking) => ProfileFooter(
          withDirections: _tab == DesignerTab.store,
          onDirections: _directions,
          // Only what is known: no "0.0 km · ~ 0 min drive".
          distanceLabel: switch (_loaded) {
            final p? when p.distanceKm > 0 => [
              Formatters.distanceShort(p.distanceKm),
              if (p.driveMinutes > 0) Formatters.driveTime(p.driveMinutes),
            ].join(' · '),
            _ => null,
          },
          onBook: booking
              ? () => context.push(AppRoutes.bookAppointment(widget.designerId))
              : null,
        ),
      );
    }
    // The owner does not book themselves; Post / Reels get Create.
    final (label, kind) = switch (_tab) {
      DesignerTab.store => (null, null),
      DesignerTab.post => ('Create Post', ContentKind.post),
      DesignerTab.reels => ('Create Reel', ContentKind.reel),
    };
    if (label == null || kind == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        MediaQuery.paddingOf(context).bottom + 10,
      ),
      child: CreateContentButton(label: label, onTap: () => _create(kind)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Light icons over the banner photo, dark once it has scrolled away.
      value: _pastBanner
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _onScroll,
                    child: FutureBuilder<DesignerProfile>(
                      future: _profile,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const _LoadingState();
                        }
                        if (snapshot.hasError) {
                          // Kept clear of the floating buttons.
                          return Padding(
                            padding: EdgeInsets.only(top: top + 64),
                            child: snapshot.error is DesignerNotFoundException
                                ? const _NotFoundState()
                                : _ErrorState(onRetry: _retry),
                          );
                        }
                        final profile = snapshot.requireData;
                        // Rebuilds only the page when the follow state changes.
                        return ListenableBuilder(
                          listenable: _follows,
                          builder: (context, _) {
                            final liveCount = _follows.followerCount(profile.id);
                            final shownProfile =
                                liveCount == null ||
                                    liveCount == profile.followerCount
                                ? profile
                                : profile.copyWith(followerCount: liveCount);
                            return _Body(
                              profile: shownProfile,
                              tab: _tab,
                              following: _follows.isFollowing(profile.id),
                            onTab: (t) => setState(() => _tab = t),
                            onFollow: _toggleFollow,
                            onReel: _openReel,
                            onSocial: _openLink,
                            onDirections: _directions,
                            owner: _isOwner
                                ? _OwnerTools(
                                    postsRevision: _postsRevision,
                                    onEditProfile: () => context.go(
                                      AppRoutes.designerProfileEdit,
                                    ),
                                    onManagePost: _managePost,
                                    onManageReel: _manageReel,
                                  )
                                : null,
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
                _footer(),
              ],
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: StoreTopButtons(
                solid: _pastBanner,
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.go(
                        _isOwner ? AppRoutes.designerHome : AppRoutes.home,
                      ),
                onShare: _shareStore,
                onMore: _isOwner ? null : _more,
                title: _loaded?.name,
                area: _loaded?.area,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What only the owner gets on their own store page.
class _OwnerTools {
  const _OwnerTools({
    required this.postsRevision,
    required this.onEditProfile,
    required this.onManagePost,
    required this.onManageReel,
  });

  final int postsRevision;
  final VoidCallback onEditProfile;
  final ValueChanged<FeedPost> onManagePost;
  final ValueChanged<DesignerReel> onManageReel;
}

class _Body extends StatelessWidget {
  const _Body({
    required this.profile,
    required this.tab,
    required this.following,
    required this.onTab,
    required this.onFollow,
    required this.onReel,
    required this.onSocial,
    required this.onDirections,
    this.owner,
  });

  final DesignerProfile profile;
  final DesignerTab tab;
  final bool following;
  final ValueChanged<DesignerTab> onTab;
  final VoidCallback onFollow;
  final ValueChanged<DesignerReel> onReel;
  final ValueChanged<StoreSocialLink> onSocial;

  /// "Map ↗" on Store Information.
  final VoidCallback onDirections;

  /// `null` for customers.
  final _OwnerTools? owner;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final owner = this.owner;
    // The owner's Store tab has no footer: keep the last row (Connect with
    // Designer) above the phone's navigation bar.
    final noFooter = owner != null && tab == DesignerTab.store;
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: 16 + (noFooter ? MediaQuery.paddingOf(context).bottom : 0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StoreBanner(profile: p),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: ProfileHeader(
              profile: p,
              following: following,
              onFollow: onFollow,
              onEditProfile: owner?.onEditProfile,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: ProfileTabs(current: tab, onTap: onTab),
          ),
          switch (tab) {
            DesignerTab.store => StoreTab(
              profile: p,
              onViewAll: (section) => switch (section) {
                'Collection' => context.push(AppRoutes.portfolio(p.id)),
                // The owner manages services on their Services tab.
                'Our New Arrivals' when owner != null => context.go(
                  AppRoutes.designerServices,
                ),
                'Our New Arrivals' => context.push(
                  AppRoutes.storeServiceList(
                    GoRouterState.of(context).uri.path,
                  ),
                ),
                _ => null,
              },
              onService: (s) => showServiceDetail(
                context,
                service: s,
                onBook: owner != null || !AppFeatures.instance.booking
                    ? null
                    : () => context.push(
                        AppRoutes.bookAppointment(p.id, serviceId: s.id),
                      ),
              ),
              onFullProfile: (o) => showDesignerAbout(context, o),
              onMap: onDirections,
              onSocial: onSocial,
              onPortfolio: (item) {
                final collection = item.collectionId;
                context.push(AppRoutes.portfolio(p.id));
                if (collection != null) {
                  context.push(AppRoutes.portfolioCollection(p.id, collection));
                }
              },
            ),
            // The designer's feed posts.
            DesignerTab.post => PostsTab(
              key: ValueKey('posts-${owner?.postsRevision}'),
              designerId: p.id,
              onMore: owner?.onManagePost,
              onPost: (post) => context.push(
                AppRoutes.designerPosts(p.id, startPostId: post.id),
              ),
            ),
            DesignerTab.reels => ReelsTab(
              profile: p,
              onReel: onReel,
              onMore: owner?.onManageReel,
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
        color: AppColors.imagePlaceholder,
        borderRadius: BorderRadius.circular(r),
      ),
    );
    // Skeleton never overflows a short screen (landscape): it runs off the
    // bottom like the page it stands in for.
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(
            double.infinity,
            MediaQuery.paddingOf(context).top + kStoreBannerHeight,
            0,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    bar(80, 80, 40),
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
                bar(double.infinity, 52),
              ],
            ),
          ),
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
        style: AppText.body(size: 14, color: AppColors.textHint),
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
            style: AppText.body(size: 14, color: AppColors.textHint),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'Retry',
              style: AppText.body(
                size: 14,
                weight: FontWeight.w600,
                color: AppColors.secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
