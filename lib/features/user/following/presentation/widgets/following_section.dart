import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/text_scale.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/app_surfaces.dart';
import '../../../feed/domain/feed_models.dart';
import '../follow_store.dart';
import '../screens/following_screen.dart';

/// USER: Profile → Following. The stores the customer follows, newest
/// first, as a row of photos with names (tap = open the store) and
/// "See all" (the Following page, with Unfollow). Reloads when a follow
/// changes anywhere in the app.
class FollowingSection extends StatefulWidget {
  const FollowingSection({super.key, this.store});

  /// `null` = the app-wide [FollowStore].
  final FollowStore? store;

  /// Stores shown in the row; "See all" has the rest.
  static const maxShown = 10;

  @override
  State<FollowingSection> createState() => _FollowingSectionState();
}

class _FollowingSectionState extends State<FollowingSection> {
  FollowStore get _follows => widget.store ?? Services.instance.followStore;

  late Future<List<FollowedDesigner>> _stores = _load();
  Set<String> _shownIds = {};
  bool _loading = false;

  /// A follow changed while loading: load again when this one ends.
  bool _stale = false;

  Future<List<FollowedDesigner>> _load() async {
    _loading = true;
    _stale = false;
    try {
      final list = await _follows.loadStores();
      _shownIds = {for (final s in list) s.id};
      return list;
    } finally {
      _loading = false;
      if (_stale) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _onFollowsChanged(),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _follows.addListener(_onFollowsChanged);
  }

  @override
  void dispose() {
    _follows.removeListener(_onFollowsChanged);
    super.dispose();
  }

  /// Followed / unfollowed somewhere else: reload when the ids differ.
  void _onFollowsChanged() {
    final ids = _follows.followingIds;
    final same = ids.length == _shownIds.length && ids.containsAll(_shownIds);
    if (!mounted || same) return;
    if (_loading) {
      _stale = true;
      return;
    }
    setState(() {
      _stores = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<FollowedDesigner>>(
      future: _stores,
      builder: (context, snap) {
        final list = snap.data;
        final count = list?.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: SectionLabel(
                    count == null || count == 0
                        ? 'Following'
                        : 'Following ($count)',
                  ),
                ),
                if (count != null && count > 0)
                  TextButton(
                    onPressed: () => context.push(AppRoutes.following),
                    child: const Text('See all'),
                  ),
              ],
            ),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: switch (snap) {
                AsyncSnapshot(connectionState: != ConnectionState.done) =>
                  const SizedBox(
                    height: 96,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                AsyncSnapshot(hasError: true) => _Message(
                  text: 'Could not load the designers you follow.',
                  action: 'Retry',
                  onAction: () => setState(() {
                    _stores = _load();
                  }),
                ),
                _ when list == null || list.isEmpty => const _Message(
                  text:
                      'Designers you follow show here. Tap Follow on a '
                      'store to keep up with its new work.',
                ),
                _ => SizedBox(
                  // Taller with large text (two-line names).
                  height: 104 + 40 * (textGrowth(context) - 1),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: list.length.clamp(0, FollowingSection.maxShown),
                    separatorBuilder: (_, _) => const SizedBox(width: 14),
                    itemBuilder: (context, i) => _StoreChip(
                      store: list[i],
                      onTap: () =>
                          context.push(AppRoutes.designerProfile(list[i].id)),
                    ),
                  ),
                ),
              },
            ),
          ],
        );
      },
    );
  }
}

class _StoreChip extends StatelessWidget {
  const _StoreChip({required this.store, required this.onTap});

  final FollowedDesigner store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = followedTitle(store);
    return Semantics(
      button: true,
      label: 'Open $title',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 72,
          child: Column(
            children: [
              Container(
                width: 60,
                height: 60,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.secondaryFill,
                    width: 1.5,
                  ),
                ),
                child: ClipOval(
                  child: AppImage(
                    store.avatarUrl,
                    width: 56,
                    height: 56,
                    semanticLabel: title,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(
                  size: 11,
                  weight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.2,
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
  const _Message({required this.text, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const AppIcon(
              AppIcons.users,
              size: 20,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: AppText.body(
                size: 12,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
          if (action case final a?)
            TextButton(onPressed: onAction, child: Text(a)),
        ],
      ),
    );
  }
}
