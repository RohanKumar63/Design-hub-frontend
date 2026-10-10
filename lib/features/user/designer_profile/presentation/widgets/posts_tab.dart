import 'package:flutter/material.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../feed/domain/feed_models.dart';
import '../../../feed/domain/feed_repository.dart';
import '../../../feed/presentation/widgets/feed_post_card.dart';

/// Post tab of a designer's store: that designer's feed posts, drawn with
/// the same [FeedPostCard] as the Feed, so likes and saves match both ways.
class PostsTab extends StatefulWidget {
  const PostsTab({
    super.key,
    required this.designerId,
    required this.onComingSoon,
    this.repository,
  });

  final String designerId;
  final ValueChanged<String> onComingSoon;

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

  /// Runs a like/save call; false (card rolls back) with a message on error.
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
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Column(
            children: [
              for (final post in posts) ...[
                FeedPostCard(
                  key: ValueKey(post.id),
                  post: post,
                  // Already on this designer's store.
                  onAuthor: () {},
                  onLike: (liked) =>
                      _send(() => _repository.setLiked(post.id, liked: liked)),
                  onSave: (saved) =>
                      _send(() => _repository.setSaved(post.id, saved: saved)),
                  // TODO(confirm): report / hide menu (same as the Feed).
                  onMore: () => widget.onComingSoon('Post options'),
                ),
                const SizedBox(height: 16),
              ],
            ],
          ),
        );
      },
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
