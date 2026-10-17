import 'package:flutter/material.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../feed/domain/feed_models.dart';
import '../../../feed/domain/feed_repository.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../designer/content/presentation/screens/my_reels_screen.dart'
    show MoreButton;

/// Post tab of a designer's store, Instagram style: a 3-column grid of the
/// designer's feed posts. Tapping one calls [onPost], which opens them as a
/// feed starting at that post.
class PostsTab extends StatefulWidget {
  const PostsTab({
    super.key,
    required this.designerId,
    required this.onPost,
    this.onMore,
    this.repository,
  });

  final String designerId;
  final ValueChanged<FeedPost> onPost;

  /// Owner only: each tile gets a "…" menu (and shows likes and pins).
  final ValueChanged<FeedPost>? onMore;

  /// `null` = the app-wide feed repository from [Services].
  final FeedRepository? repository;

  @override
  State<PostsTab> createState() => _PostsTabState();
}

class _PostsTabState extends State<PostsTab> {
  FeedRepository get _repository => widget.repository ?? Services.instance.feed;

  late Future<List<FeedPost>> _posts = _load();

  Future<List<FeedPost>> _load() =>
      _repository.loadDesignerPosts(widget.designerId);

  @override
  void didUpdateWidget(PostsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.designerId != widget.designerId) _posts = _load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<FeedPost>>(
      future: _posts,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }
        if (snapshot.hasError) {
          return _Message(
            text: 'Could not load posts.',
            actionLabel: 'Retry',
            onAction: () => setState(() => _posts = _load()),
          );
        }
        final posts = snapshot.requireData;
        if (posts.isEmpty) return const _Message(text: 'No posts yet.');
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
          ),
          itemCount: posts.length,
          itemBuilder: (_, i) => _PostTile(
            post: posts[i],
            onTap: () => widget.onPost(posts[i]),
            onMore: widget.onMore == null
                ? null
                : () => widget.onMore!(posts[i]),
          ),
        );
      },
    );
  }
}

class _PostTile extends StatelessWidget {
  const _PostTile({required this.post, required this.onTap, this.onMore});

  final FeedPost post;
  final VoidCallback onTap;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final photos = post.mediaUrls.length;
    final tile = Semantics(
      button: true,
      label: '${post.title}, $photos ${photos == 1 ? 'photo' : 'photos'}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppImage(post.mediaUrls.isEmpty ? null : post.mediaUrls.first),
              // More than one photo: carousel mark, like Instagram.
              if (photos > 1 && onMore == null)
                const Positioned(
                  top: 6,
                  right: 6,
                  child: AppIcon(
                    AppIcons.layers,
                    size: 16,
                    color: AppColors.surface,
                  ),
                ),
              if (onMore != null) ...[
                if (post.isPinned)
                  const Positioned(
                    top: 6,
                    left: 6,
                    child: AppIcon(
                      AppIcons.pin,
                      size: 14,
                      color: AppColors.onPrimary,
                    ),
                  ),
                Positioned(
                  left: 6,
                  bottom: 5,
                  child: Row(
                    children: [
                      const AppIcon(
                        AppIcons.heart,
                        size: 13,
                        color: AppColors.surface,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        Formatters.compactCount(post.likeCount),
                        style: AppText.body(
                          size: 10,
                          weight: FontWeight.w600,
                          color: AppColors.surface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (onMore == null) return tile;
    // Outside the tile's label so screen readers reach the menu.
    return Stack(
      fit: StackFit.expand,
      children: [
        tile,
        Positioned(
          top: 5,
          right: 5,
          child: MoreButton(onTap: onMore!, label: post.title),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          children: [
            Text(
              text,
              style: AppText.body(size: 14, color: AppColors.textHint),
            ),
            if (actionLabel != null)
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ),
      ),
    );
  }
}
