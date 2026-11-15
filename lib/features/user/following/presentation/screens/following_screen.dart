import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../../feed/domain/feed_models.dart';

/// USER: Feed → Designers You Follow → See All. Every followed designer,
/// with Unfollow; a row opens the store.
class FollowingScreen extends StatefulWidget {
  const FollowingScreen({super.key});

  @override
  State<FollowingScreen> createState() => _FollowingScreenState();
}

class _FollowingScreenState extends State<FollowingScreen> {
  late Future<List<FollowedDesigner>> _list = _load();

  /// The error (if any) is shown by [AsyncView]; `ignore` only stops it
  /// being reported again as uncaught when the page closes first.
  Future<List<FollowedDesigner>> _load() =>
      Services.instance.followStore.loadStores()..ignore();

  @override
  Widget build(BuildContext context) {
    final follows = Services.instance.followStore;
    return SimplePage(
      title: 'Following',
      subtitle: 'Designers whose posts and reels you see first.',
      children: [
        AsyncView<List<FollowedDesigner>>(
          future: _list,
          onRetry: () => setState(() => _list = _load()),
          isEmpty: (l) => l.isEmpty,
          emptyMessage: 'You are not following anyone yet.',
          emptyIcon: AppIcons.users,
          builder: (context, list) => ListenableBuilder(
            listenable: follows,
            builder: (context, _) => Column(
              children: [
                for (final d in list)
                  PageCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: InkWell(
                      onTap: () =>
                          context.push(AppRoutes.designerProfile(d.id)),
                      child: Row(
                        children: [
                          ClipOval(
                            child: AppImage(d.avatarUrl, width: 48, height: 48),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  followedTitle(d),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body(
                                    size: 14,
                                    weight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                if (followedSubtitle(d) case final sub
                                    when sub.isNotEmpty)
                                  Text(
                                    sub,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.body(
                                      size: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          _FollowButton(
                            following: follows.isFollowing(d.id),
                            onTap: () async {
                              final ok = await follows.toggle(d.id);
                              if (!ok && context.mounted) {
                                showPageToast(
                                  context,
                                  'Could not update. Try again.',
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A followed store's first line: its name, else `@handle`.
String followedTitle(FollowedDesigner d) => d.name.isNotEmpty
    ? d.name
    : d.handle.isNotEmpty
    ? '@${d.handle}'
    : 'Designer';

/// Second line: category, else `@handle` when the name is the first line.
String followedSubtitle(FollowedDesigner d) => d.category.isNotEmpty
    ? d.category
    : d.name.isNotEmpty && d.handle.isNotEmpty
    ? '@${d.handle}'
    : '';

class _FollowButton extends StatelessWidget {
  const _FollowButton({required this.following, required this.onTap});

  final bool following;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return following
        ? OutlinedButton(onPressed: onTap, child: const Text('Following'))
        : FilledButton(onPressed: onTap, child: const Text('Follow'));
  }
}
