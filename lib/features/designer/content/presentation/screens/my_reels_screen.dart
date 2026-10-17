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
import '../widgets/content_actions.dart';
import 'post_editor_screen.dart' show EditorResult;

/// DESIGNER: their own reels to manage (Figma 503:441). Tap a reel to play
/// it, "…" for its actions, Create for a new one.
class MyReelsScreen extends StatefulWidget {
  const MyReelsScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final ContentRepository? repository;

  @override
  State<MyReelsScreen> createState() => _MyReelsScreenState();
}

class _MyReelsScreenState extends State<MyReelsScreen> {
  ContentRepository get _repository =>
      widget.repository ?? Services.instance.content;

  late Future<List<ContentSummary>> _reels = _repository.loadMyReels();

  void _reload() => setState(() => _reels = _repository.loadMyReels());

  Future<void> _create() async {
    final result = await context.push<EditorResult>(AppRoutes.designerReelNew);
    if (result == null || !mounted) return;
    _reload();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Reel posted')));
  }

  Future<void> _manage(ContentSummary reel) async {
    final changed = await manageContent(
      context,
      kind: ContentKind.reel,
      item: reel,
      repository: widget.repository,
    );
    if (changed && mounted) _reload();
  }

  Future<void> _play(ContentSummary reel) async {
    await context.push(AppRoutes.myReels(startReelId: reel.id));
    // The player can delete a reel.
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 56,
              width: double.infinity,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    'Reels',
                    style: AppText.heading(
                      size: 26,
                      weight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  Positioned(
                    left: 6,
                    child: IconButton(
                      tooltip: 'Back',
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go(AppRoutes.designerHome),
                      icon: const AppIcon(
                        AppIcons.chevronLeft,
                        size: 25,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 14,
                    child: FilledButton.icon(
                      onPressed: _create,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const AppIcon(
                        AppIcons.plus,
                        size: 16,
                        color: AppColors.surface,
                      ),
                      label: Text(
                        'Create',
                        style: AppText.body(
                          size: 12,
                          weight: FontWeight.w500,
                          color: AppColors.surface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),
            Expanded(
              child: FutureBuilder<List<ContentSummary>>(
                future: _reels,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: TextButton(
                        onPressed: _reload,
                        child: const Text('Could not load reels. Retry'),
                      ),
                    );
                  }
                  final reels = snapshot.requireData;
                  if (reels.isEmpty) {
                    return Center(
                      child: Text(
                        'No reels yet. Create your first one.',
                        style: AppText.body(
                          size: 14,
                          color: AppColors.textHint,
                        ),
                      ),
                    );
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 7,
                          mainAxisSpacing: 16,
                          childAspectRatio: 124 / 214,
                        ),
                    itemCount: reels.length,
                    itemBuilder: (_, i) => ReelManageTile(
                      reel: reels[i],
                      onTap: () => _play(reels[i]),
                      onMore: () => _manage(reels[i]),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
              child: CreateContentButton(label: 'Create Reel', onTap: _create),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reel tile with play mark, length, "…" menu, title and date.
class ReelManageTile extends StatelessWidget {
  const ReelManageTile({
    super.key,
    required this.reel,
    required this.onTap,
    required this.onMore,
  });

  final ContentSummary reel;
  final VoidCallback onTap;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          // The "…" sits outside the play label so screen readers reach it.
          child: Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                button: true,
                label: 'Play ${reel.title}',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: onTap,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AppImage(reel.coverUrl),
                        Center(
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: AppColors.scrimStrong,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.surface,
                                width: 1.5,
                              ),
                            ),
                            child: const Center(
                              child: AppIcon(
                                AppIcons.play,
                                size: 14,
                                color: AppColors.surface,
                              ),
                            ),
                          ),
                        ),
                        if (reel.duration != null)
                          Positioned(
                            left: 6,
                            bottom: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.scrimStrong,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                Formatters.clock(reel.duration!),
                                style: AppText.body(
                                  size: 10,
                                  weight: FontWeight.w500,
                                  color: AppColors.surface,
                                ),
                              ),
                            ),
                          ),
                        if (reel.isPinned)
                          const Positioned(
                            left: 6,
                            top: 6,
                            child: AppIcon(
                              AppIcons.pin,
                              size: 14,
                              color: AppColors.surface,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 5,
                right: 5,
                child: MoreButton(onTap: onMore, label: reel.title),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          reel.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body(
            size: 11,
            weight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          Formatters.dateShortUs(reel.createdAt),
          style: AppText.body(size: 10, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

/// White rounded "…" button on owner tiles.
class MoreButton extends StatelessWidget {
  const MoreButton({super.key, required this.onTap, required this.label});

  final VoidCallback onTap;

  /// What the menu is for (screen readers).
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Options for $label',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Center(
            child: AppIcon(
              AppIcons.ellipsis,
              size: 16,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-width "+ Create Post / Create Reel" button.
class CreateContentButton extends StatelessWidget {
  const CreateContentButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 46,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppIcon(
                  AppIcons.plus,
                  size: 20,
                  color: AppColors.onPrimary,
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w500,
                    color: AppColors.surface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
