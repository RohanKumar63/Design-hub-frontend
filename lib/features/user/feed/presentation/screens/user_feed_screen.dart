import '../widgets/post_options.dart';
import '../../../../../core/widgets/state_views.dart';
import '../../../../../core/widgets/tap_target.dart';
import '../../../../../core/utils/text_scale.dart';
import '../../../../../core/widgets/hide_on_scroll.dart';
import '../../../../../core/widgets/responsive.dart';
import '../../../../../app/di/services.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/constants/app_images.dart';
import '../../../../../core/widgets/app_logo.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/state/data_refresh.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/feed_models.dart';
import '../../domain/feed_repository.dart';
import '../widgets/feed_post_card.dart';
import '../../../following/presentation/follow_store.dart';
import '../../../notifications/presentation/user_notification_bell.dart';
import '../../../rewards/presentation/like_rewards.dart';
import '../../../auth/presentation/require_account.dart';
import '../../../../reporting/presentation/block_store.dart';

/// Feed tab (Figma 515:1047): search, filter chips, followed designers and
/// designer posts.
class UserFeedScreen extends StatefulWidget {
  const UserFeedScreen({super.key, this.repository, this.followStore});

  /// `null` = the app-wide one from [Services] (mock or API).
  final FeedRepository? repository;

  /// `null` = the app-wide store from [Services].
  final FollowStore? followStore;

  @override
  State<UserFeedScreen> createState() => _UserFeedScreenState();
}

class _UserFeedScreenState extends State<UserFeedScreen> {
  FeedRepository get _repository => widget.repository ?? Services.instance.feed;

  FollowStore get _follows =>
      widget.followStore ?? Services.instance.followStore;

  FeedFilter _filter = FeedFilter.forYou;
  late Future<FeedPage> _feed = _load();
  Set<String>? _lastFollowing;

  /// Errors are shown by the page's FutureBuilder; `ignore` stops one being
  /// reported again as uncaught when the page is covered (e.g. Following)
  /// before it finishes.
  Future<FeedPage> _load() => _repository.loadFeed(_filter)..ignore();

  @override
  void initState() {
    super.initState();
    _follows.addListener(_onFollowsChanged);
    DataRefresh.instance.addListener(_silentRefresh);
    _follows.ensureLoaded().ignore();
  }

  @override
  void dispose() {
    DataRefresh.instance.removeListener(_silentRefresh);
    _follows.removeListener(_onFollowsChanged);
    super.dispose();
  }

  void _silentRefresh() {
    if (!mounted) return;
    final filter = _filter;
    _load()
        .then((page) {
          if (mounted && filter == _filter) {
            setState(() => _feed = Future.value(page));
          }
        })
        .catchError((_) {});
  }

  /// Someone was followed / unfollowed (e.g. on a store page): refresh the
  /// "Designers You Follow" row and the Following filter without a spinner.
  void _onFollowsChanged() {
    final ids = _follows.followingIds;
    if (_lastFollowing != null && setEquals(_lastFollowing, ids)) return;
    final first = _lastFollowing == null;
    _lastFollowing = ids;
    if (first) return;
    final filter = _filter;
    _load()
        .then((page) {
          if (mounted && filter == _filter) {
            setState(() => _feed = Future.value(page));
          }
        })
        .catchError((_) {});
  }

  Future<bool> _send(Future<void> Function() call) async {
    try {
      await call();
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Could not update. Try again.')),
          );
      }
      return false;
    }
  }

  void _reload() => setState(() {
    _feed = _load();
  });

  void _pickFilter(FeedFilter f) {
    if (f == _filter) return;
    setState(() {
      _filter = f;
      _feed = _load();
    });
  }

  void _openDesigner(String id) => context.push(AppRoutes.designerProfile(id));

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const HideOnScrollHeader(child: _Header()),
            Expanded(
              child: ResponsiveCenter(
                maxWidth: 760,
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    PaintingBinding.instance.imageCache.clear();
                    await DefaultCacheManager().emptyCache();
                    _reload();
                    await _feed.catchError(
                      (_) => const FeedPage(followed: [], posts: []),
                    );
                  },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  // Room for the floating bottom nav.
                  padding: EdgeInsets.only(bottom: bottomInset + 120),
                  children: [
                    const SizedBox(height: 8),
                    _FilterChips(selected: _filter, onSelected: _pickFilter),
                    FutureBuilder<FeedPage>(
                      future: _feed,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const _LoadingState();
                        }
                        if (snapshot.hasError) {
                          return _ErrorState(onRetry: _reload);
                        }
                        final page = snapshot.requireData;
                        return ListenableBuilder(
                          listenable: BlockedStoresStore.instance,
                          builder: (context, _) {
                            final blocked = BlockedStoresStore.instance;
                            final visibleFollowed = [
                              for (final d in page.followed)
                                if (!blocked.isBlocked(d.id)) d,
                            ];
                            final visiblePosts = [
                              for (final p in page.posts)
                                if (!blocked.isBlocked(p.designerId)) p,
                            ];
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (visibleFollowed.isNotEmpty) ...[
                                  _FollowedHeader(
                                    onSeeAll: () =>
                                        context.push(AppRoutes.following),
                                  ),
                                  _FollowedRow(
                                    designers: visibleFollowed,
                                    onTap: _openDesigner,
                                  ),
                                ],
                                if (visiblePosts.isEmpty)
                                  const _EmptyState()
                                else
                                  for (final post in visiblePosts)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        8,
                                        10,
                                        8,
                                        0,
                                      ),
                                      child: FeedPostCard(
                                        key: ValueKey(post.id),
                                        post: post,
                                        onAuthor: () =>
                                            _openDesigner(post.designerId),
                                        onLike: (liked) async {
                                          if (!await requireAccount(
                                            context,
                                            reason: 'like posts and earn coins',
                                          )) {
                                            return false;
                                          }
                                          final ok = await _send(
                                            () => _repository.setLiked(
                                              post.id,
                                              liked: liked,
                                            ),
                                          );
                                          // 1 coin from the designer (once
                                          // per post).
                                          if (ok && liked && context.mounted) {
                                            LikeRewards.onLiked(
                                              context,
                                              designerId: post.designerId,
                                              contentId: post.id,
                                              isReel: false,
                                            );
                                          }
                                          return ok;
                                        },
                                        onSave: (saved) async {
                                          if (!await requireAccount(
                                            context,
                                            reason: 'save posts',
                                          )) {
                                            return false;
                                          }
                                          return _send(
                                            () => _repository.setSaved(
                                              post.id,
                                              saved: saved,
                                            ),
                                          );
                                        },
                                        onMore: () =>
                                            showPostOptions(context, post),
                                      ),
                                    ),
                              ],
                            );
                          },
                        );
                      },
                    ),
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
}

/// Logo, notification bell and the user's avatar.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      child: SizedBox(
        height: 42,
        child: Row(
          children: [
            Image.asset(
              AppImages.logoWordmark,
              height: 38,
              semanticLabel: AppLogo.name,
            ),
            const Spacer(),
            const UserNotificationBell(
              outlined: false,
              size: 32,
              iconSize: 24,
              dotBorderColor: AppColors.background,
            ),
            const SizedBox(width: 15),
            Semantics(
              button: true,
              label: 'Profile',
              child: GestureDetector(
                onTap: () => context.go(AppRoutes.profile),
                child: MinTapArea(
                  child: ClipOval(
                    child: AppImage(
                      Session.avatarUrl,
                      width: 32,
                      height: 32,
                      semanticLabel: 'Your profile picture',
                    ),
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

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.selected, required this.onSelected});

  final FeedFilter selected;
  final ValueChanged<FeedFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 26,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: FeedFilter.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final f = FeedFilter.values[i];
          final on = f == selected;
          return Semantics(
            button: true,
            selected: on,
            child: GestureDetector(
              onTap: () => onSelected(f),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: on ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Text(
                  f.label,
                  style: AppText.body(
                    size: 10,
                    weight: on ? FontWeight.w600 : FontWeight.w500,
                    color: on ? AppColors.surface : AppColors.textPrimary,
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

class _FollowedHeader extends StatelessWidget {
  const _FollowedHeader({required this.onSeeAll});

  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    // Same height as before; "See All" now has a 48 px touch area.
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Designers You Follow',
                style: AppText.heading(
                  size: 16,
                  weight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 20 / 16,
                ),
              ),
            ),
            Semantics(
              button: true,
              child: GestureDetector(
                onTap: onSeeAll,
                behavior: HitTestBehavior.opaque,
                child: MinTapArea(
                  minWidth: 0,
                  child: Row(
                    children: [
                      Text(
                        'See All',
                        style: AppText.body(
                          size: 12,
                          weight: FontWeight.w500,
                          color: AppColors.secondary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      AppIcon(
                        AppIcons.arrowRight,
                        size: 12,
                        color: AppColors.secondary,
                      ),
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
}

class _FollowedRow extends StatelessWidget {
  const _FollowedRow({required this.designers, required this.onTap});

  final List<FollowedDesigner> designers;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // 54 px avatar + its name, which grows with the system text size.
      height: 54 + 18 * textGrowth(context),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: designers.length,
        separatorBuilder: (_, _) => const SizedBox(width: 25),
        itemBuilder: (_, i) {
          final d = designers[i];
          return Semantics(
            button: true,
            label: d.handle,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => onTap(d.id),
              child: SizedBox(
                width: 76,
                child: Column(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      padding: const EdgeInsets.all(1.6),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.warning,
                          width: 1.4,
                        ),
                      ),
                      child: ClipOval(
                        child: AppImage(d.avatarUrl, width: 48, height: 48),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      d.handle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppText.body(
                        size: 10,
                        color: AppColors.textPrimary,
                        height: 10 / 8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 48),
    child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) => EmptyState(
    message: 'No posts here yet.',
    actionLabel: 'Discover designers',
    onAction: () => context.go(AppRoutes.search),
  );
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
