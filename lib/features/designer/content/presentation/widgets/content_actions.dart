import '../../../../../core/utils/share_launcher.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/content_models.dart';
import '../screens/post_editor_screen.dart' show EditorResult;
import 'editor_widgets.dart';

enum ContentKind {
  post('Post', 'post'),
  reel('Reel', 'reel');

  const ContentKind(this.label, this.word);

  final String label;
  final String word;
}

enum _Action { edit, insights, save, share, delete }

/// Opens the owner's action sheet for a post (Figma 499:936) or reel
/// (499:1910) and carries out the choice: edit, pin, delete, …
/// Returns true when something changed, so the caller reloads its list.
Future<bool> manageContent(
  BuildContext context, {
  required ContentKind kind,
  required ContentSummary item,
  ContentRepository? repository,
}) async {
  final repo = repository ?? Services.instance.content;
  var changed = false;

  final action = await showModalBottomSheet<_Action>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _ActionsSheet(
      kind: kind,
      item: item,
      onPin: (pinned) async {
        try {
          kind == ContentKind.post
              ? await repo.setPostPinned(item.id, pinned: pinned)
              : await repo.setReelPinned(item.id, pinned: pinned);
          changed = true;
          return true;
        } catch (_) {
          return false;
        }
      },
    ),
  );
  if (!context.mounted) return changed;

  void toast(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  switch (action) {
    case null:
      break;
    case _Action.edit:
      final result = await context.push<EditorResult>(
        kind == ContentKind.post
            ? AppRoutes.designerPostEdit(item.id)
            : AppRoutes.designerReelEdit(item.id),
      );
      if (result != null && context.mounted) {
        changed = true;
        toast(
          result == EditorResult.deleted
              ? '${kind.label} deleted'
              : '${kind.label} updated',
        );
      }
    case _Action.delete:
      if (!await confirmDelete(context, kind.word)) break;
      try {
        kind == ContentKind.post
            ? await repo.deletePost(item.id)
            : await repo.deleteReel(item.id);
        changed = true;
        if (context.mounted) toast('${kind.label} deleted');
      } catch (_) {
        if (context.mounted) toast('Could not delete. Try again.');
      }
    case _Action.insights:
      context.push(AppRoutes.designerContentInsights(kind.word, item.id));
    case _Action.save:
      // The share sheet's "Save image" keeps it in the phone's gallery.
      final cover = item.coverUrl;
      final ok =
          cover != null &&
          await Services.instance.share.shareImage(cover, text: item.title);
      if (!ok && context.mounted) toast('Could not open the share sheet.');
    case _Action.share:
      final ok = await Services.instance.share.shareText(
        '${item.title} on DesignHub\n'
        '${kind == ContentKind.reel ? ShareLinks.reel(item.id) : ShareLinks.post(item.id)}',
        subject: item.title,
      );
      if (!ok && context.mounted) toast('Could not open the share sheet.');
  }
  return changed;
}

class _ActionsSheet extends StatefulWidget {
  const _ActionsSheet({
    required this.kind,
    required this.item,
    required this.onPin,
  });

  final ContentKind kind;
  final ContentSummary item;

  /// Saves the pin; false = failed (the switch flips back).
  final Future<bool> Function(bool pinned) onPin;

  @override
  State<_ActionsSheet> createState() => _ActionsSheetState();
}

class _ActionsSheetState extends State<_ActionsSheet> {
  late bool _pinned = widget.item.isPinned;

  Future<void> _togglePin(bool value) async {
    setState(() => _pinned = value);
    final ok = await widget.onPin(value);
    if (!ok && mounted) {
      setState(() => _pinned = !value);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isReel = widget.kind == ContentKind.reel;
    final label = widget.kind.label;
    void pick(_Action a) => Navigator.pop(context, a);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: AppImage(item.coverUrl, width: 62, height: 58),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 13,
                          weight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (item.duration != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          Formatters.clock(item.duration!),
                          style: AppText.body(
                            size: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 3),
                      Text(
                        Formatters.dateShortUs(item.createdAt),
                        style: AppText.body(
                          size: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Tooltip(
                  message: 'Close',
                  child: Material(
                    color: AppColors.surfaceVariant,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.pop(context),
                      child: const SizedBox(
                        width: 28,
                        height: 28,
                        child: Center(
                          child: AppIcon(
                            AppIcons.x,
                            size: 16,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _Row(
                    icon: AppIcons.pencil,
                    label: 'Edit $label',
                    onTap: () => pick(_Action.edit),
                  ),
                  const _Divider(),
                  _Row(
                    icon: AppIcons.chartColumn,
                    label: 'View Insights',
                    onTap: () => pick(_Action.insights),
                  ),
                  const _Divider(),
                  _Row(
                    icon: AppIcons.pin,
                    label: 'Pin to Profile',
                    onTap: () => _togglePin(!_pinned),
                    trailing: Switch(
                      value: _pinned,
                      onChanged: _togglePin,
                      activeThumbColor: AppColors.onPrimary,
                      activeTrackColor: AppColors.primary,
                      inactiveThumbColor: AppColors.onPrimary,
                      inactiveTrackColor: AppColors.border,
                      trackOutlineColor: const WidgetStatePropertyAll(
                        Colors.transparent,
                      ),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  const _Divider(),
                  _Row(
                    icon: AppIcons.download,
                    label: 'Save to Device',
                    onTap: () => pick(_Action.save),
                  ),
                  if (isReel) ...[
                    const _Divider(),
                    _Row(
                      icon: AppIcons.share2,
                      label: 'Share Reel',
                      onTap: () => pick(_Action.share),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: isReel ? 26 : 12),
            Semantics(
              button: true,
              label: 'Delete $label',
              excludeSemantics: true,
              child: Material(
                color: AppColors.errorBg,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => pick(_Action.delete),
                  child: SizedBox(
                    height: 56,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const AppIcon(
                          AppIcons.trash2,
                          size: 22,
                          color: AppColors.error,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Delete $label',
                          style: AppText.body(
                            size: 12,
                            weight: FontWeight.w500,
                            color: AppColors.error,
                          ),
                        ),
                      ],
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

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                AppIcon(icon, size: 18, color: AppColors.textPrimary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: AppText.body(
                      size: 12,
                      weight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                trailing ??
                    const AppIcon(
                      AppIcons.chevronRight,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: AppColors.divider);
}
