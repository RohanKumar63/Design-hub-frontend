import 'package:flutter/material.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../feed/domain/feed_models.dart';
import '../../../feed/domain/feed_repository.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';

/// Post tab of a designer's store, Instagram style: a 3-column grid of the
/// designer's feed posts. Tapping one calls [onPost], which opens them as a
/// feed starting at that post.
class PostsTab extends StatefulWidget {
  const PostsTab({
    super.key,
    required this.designerId,
    required this.onPost,
    this.repository,
  });

  final String designerId;
  final ValueChanged<FeedPost> onPost;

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
              child: CircularProgressIndicator(color: AppColors.bush),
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
          itemBuilder: (_, i) =>
              _PostTile(post: posts[i], onTap: () => widget.onPost(posts[i])),
        );
      },
    );
  }
}

class _PostTile extends StatelessWidget {
  const _PostTile({required this.post, required this.onTap});

  final FeedPost post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final photos = post.mediaUrls.length;
    return Semantics(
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
              if (photos > 1)
                const Positioned(
                  top: 6,
                  right: 6,
                  child: AppIcon(
                    AppIcons.layers,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ),
      ),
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
            Text(text, style: AppText.body(size: 14, color: AppColors.taupe)),
            if (actionLabel != null)
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ),
      ),
    );
  }
}
