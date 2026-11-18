import '../../../feed/presentation/widgets/post_options.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../feed/domain/feed_models.dart';
import '../../../feed/domain/feed_repository.dart';
import '../../../feed/presentation/widgets/feed_post_card.dart';
import '../../../rewards/presentation/like_rewards.dart';
import '../../../auth/presentation/require_account.dart';

/// One designer's posts as a feed (Instagram "tap a grid tile"), opened
/// from the store's Post tab and scrolled to the tapped post. Uses the
/// Feed's [FeedPostCard], so likes and saves match the Feed.
class DesignerPostsScreen extends StatefulWidget {
  const DesignerPostsScreen({
    super.key,
    required this.designerId,
    this.startPostId,
    this.repository,
  });

  final String designerId;

  /// The tapped tile; the page opens scrolled to it.
  final String? startPostId;

  /// `null` = the app-wide feed repository from [Services].
  final FeedRepository? repository;

  @override
  State<DesignerPostsScreen> createState() => _DesignerPostsScreenState();
}

class _DesignerPostsScreenState extends State<DesignerPostsScreen> {
  FeedRepository get _repository => widget.repository ?? Services.instance.feed;

  late Future<List<FeedPost>> _posts = _load();
  final _startKey = GlobalKey();
  bool _scrolledToStart = false;

  Future<List<FeedPost>> _load() =>
      _repository.loadDesignerPosts(widget.designerId);

  void _back() => context.canPop()
      ? context.pop()
      : context.go(AppRoutes.designerProfile(widget.designerId, tab: 'post'));

  /// Jumps (no animation) to the tapped post once the list is laid out.
  void _scrollToStart() {
    if (_scrolledToStart) return;
    _scrolledToStart = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _startKey.currentContext;
      if (target != null) Scrollable.ensureVisible(target);
    });
  }

  Future<bool> _send(Future<void> Function() call) async {
    try {
      await call();
      return true;
    } catch (_) {
      _toast('Could not update. Try again.');
      return false;
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<List<FeedPost>>(
          future: _posts,
          builder: (context, snapshot) {
            final posts = snapshot.data;
            return Column(
              children: [
                _TopBar(
                  handle: posts == null || posts.isEmpty
                      ? null
                      : posts.first.handle,
                  onBack: _back,
                ),
                Expanded(child: _body(snapshot)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _body(AsyncSnapshot<List<FeedPost>> snapshot) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (snapshot.hasError) {
      return Center(
        child: TextButton(
          onPressed: () => setState(() => _posts = _load()),
          child: const Text('Could not load posts. Retry'),
        ),
      );
    }
    final posts = snapshot.requireData;
    if (posts.isEmpty) {
      return Center(
        child: Text(
          'No posts yet.',
          style: AppText.body(size: 14, color: AppColors.textHint),
        ),
      );
    }
    _scrollToStart();
    // A Column (not a lazy list) so the tapped post exists to scroll to.
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        children: [
          for (final post in posts) ...[
            FeedPostCard(
              key: post.id == widget.startPostId
                  ? _startKey
                  : ValueKey(post.id),
              post: post,
              // The author is this store: go back to it.
              onAuthor: _back,
              onLike: (liked) async {
                if (!await requireAccount(
                  context,
                  reason: 'like posts and earn coins',
                )) {
                  return false;
                }
                final ok = await _send(
                  () => _repository.setLiked(post.id, liked: liked),
                );
                // 1 coin from this designer (once per post).
                if (ok && liked && mounted) {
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
                if (!await requireAccount(context, reason: 'save posts')) {
                  return false;
                }
                return _send(() => _repository.setSaved(post.id, saved: saved));
              },
              onMore: () => showPostOptions(context, post, showStore: false),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.handle, required this.onBack});

  final String? handle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: onBack,
            icon: const AppIcon(
              AppIcons.chevronLeft,
              size: 24,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (handle != null)
                  Text(
                    handle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                Text(
                  'Posts',
                  style: AppText.heading(
                    size: 20,
                    weight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
