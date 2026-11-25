import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/share_launcher.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../../auth/presentation/require_account.dart';
import '../../domain/feed_models.dart';

/// The "…" on a post (Feed and a store's posts): share it, open the store
/// ([showStore] false when already on that store) or report it.
Future<void> showPostOptions(
  BuildContext context,
  FeedPost post, {
  bool showStore = true,
}) async {
  final action = await showModalBottomSheet<String>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Option(
              icon: AppIcons.share,
              label: 'Share post',
              onTap: () => Navigator.of(sheet).pop('share'),
            ),
            if (showStore)
              _Option(
                icon: AppIcons.store,
                label: 'View @${post.handle}',
                onTap: () => Navigator.of(sheet).pop('store'),
              ),
            _Option(
              icon: AppIcons.flag,
              label: 'Report post',
              danger: true,
              onTap: () => Navigator.of(sheet).pop('report'),
            ),
          ],
        ),
      ),
    ),
  );
  if (!context.mounted) return;
  switch (action) {
    case 'share':
      final ok = await Services.instance.share.shareText(
        '${post.title} by @${post.handle} on Flaunze\n'
        '${ShareLinks.post(post.id)}',
        subject: post.title,
      );
      if (!ok && context.mounted) {
        showPageToast(context, 'Could not open the share sheet.');
      }
    case 'store':
      context.push(AppRoutes.designerProfile(post.designerId));
    case 'report':
      if (!await requireAccount(context, reason: 'report posts')) return;
      if (!context.mounted) return;
      await _report(context, post);
  }
}

const _reasons = [
  'Spam or misleading',
  'Inappropriate content',
  'Not their own work',
  'Something else',
];

Future<void> _report(BuildContext context, FeedPost post) async {
  final reason = await showDialog<String>(
    context: context,
    builder: (dialog) => SimpleDialog(
      title: const Text('Why are you reporting this?'),
      children: [
        for (final r in _reasons)
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialog).pop(r),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(r),
            ),
          ),
      ],
    ),
  );
  if (reason == null || !context.mounted) return;
  try {
    await Services.instance.feed.reportPost(post.id, reason);
    if (context.mounted) {
      showPageToast(context, 'Thanks. Our team will review this post.');
    }
  } catch (_) {
    if (context.mounted) showPageToast(context, 'Could not send. Try again.');
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.error : AppColors.textPrimary;
    return ListTile(
      leading: AppIcon(icon, size: 22, color: color),
      title: Text(
        label,
        style: AppText.body(size: 15, weight: FontWeight.w500, color: color),
      ),
      onTap: onTap,
    );
  }
}
