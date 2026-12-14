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
import '../../../../reporting/domain/content_report.dart';
import '../../../../reporting/presentation/block_store.dart';
import '../../../../reporting/presentation/report_sheet.dart';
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
            _Option(
              icon: AppIcons.userX,
              label: 'Block @${post.handle}',
              danger: true,
              onTap: () => Navigator.of(sheet).pop('block'),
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
      await showReportContentSheet(
        context,
        designerId: post.designerId,
        postId: post.id,
        contentType: ReportContentType.post,
      );
    case 'block':
      await confirmAndBlockDesigner(
        context,
        designerId: post.designerId,
        designerName: '@${post.handle}',
        postId: post.id,
        contentType: ReportContentType.post,
      );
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
