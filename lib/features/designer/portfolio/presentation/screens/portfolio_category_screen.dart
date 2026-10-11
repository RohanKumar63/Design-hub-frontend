import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/media/media_picker.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/confirm_dialog.dart';
import '../../domain/designer_portfolio.dart';
import '../widgets/portfolio_dialogs.dart';
import '../widgets/portfolio_image_widgets.dart';

/// DESIGNER: one portfolio category. Add more images (any number), remove
/// one, rename or delete the category.
class PortfolioCategoryScreen extends StatefulWidget {
  const PortfolioCategoryScreen({
    super.key,
    required this.categoryId,
    this.repository,
    this.picker = const GalleryMediaPicker(),
  });

  final String categoryId;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerPortfolioRepository? repository;
  final MediaPicker picker;

  @override
  State<PortfolioCategoryScreen> createState() =>
      _PortfolioCategoryScreenState();
}

class _PortfolioCategoryScreenState extends State<PortfolioCategoryScreen> {
  DesignerPortfolioRepository get _repository =>
      widget.repository ?? Services.instance.designerPortfolio;

  PortfolioCategory? _category;
  Object? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final c = await _repository.loadCategory(widget.categoryId);
      if (mounted) setState(() => _category = c);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _back() => context.canPop()
      ? context.pop()
      : context.go(AppRoutes.designerPortfolio);

  /// Runs a change that returns the updated category.
  Future<void> _apply(
    Future<PortfolioCategory> Function() change,
    String done,
  ) async {
    setState(() => _busy = true);
    try {
      final updated = await change();
      if (!mounted) return;
      setState(() => _category = updated);
      _toast(done);
    } catch (_) {
      if (mounted) _toast('Could not update. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addImages() async {
    final picked = await pickPortfolioImages(context, widget.picker);
    if (picked.isEmpty || !mounted) return;
    await _apply(
      () => _repository.addImages(widget.categoryId, picked),
      picked.length == 1 ? 'Image added' : '${picked.length} images added',
    );
  }

  Future<void> _remove(String url) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Remove this image?',
      message: 'It will be removed from this category.',
      confirmLabel: 'Remove',
      cancelLabel: 'Cancel',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await _apply(
      () => _repository.removeImage(widget.categoryId, url),
      'Image removed',
    );
  }

  Future<void> _rename() async {
    final renamed = await renamePortfolioCategory(
      context,
      _repository,
      _category!,
    );
    if (renamed != null && mounted) {
      setState(() => _category = renamed);
      _toast('Category renamed');
    }
  }

  Future<void> _delete() async {
    final deleted = await deletePortfolioCategory(
      context,
      _repository,
      _category!,
    );
    if (deleted && mounted) _back();
  }

  @override
  Widget build(BuildContext context) {
    final c = _category;
    return Scaffold(
      backgroundColor: AppColors.portfolioPageBg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: _back,
                    icon: const AppIcon(
                      AppIcons.chevronLeft,
                      size: 20,
                      color: AppColors.portfolioTeal,
                    ),
                    label: Text(
                      'Back',
                      style: AppText.body(
                        size: 15,
                        weight: FontWeight.w600,
                        color: AppColors.portfolioTeal,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (c != null) ...[
                    IconButton(
                      tooltip: 'Rename category',
                      onPressed: _busy ? null : _rename,
                      icon: const AppIcon(
                        AppIcons.pencil,
                        size: 20,
                        color: AppColors.portfolioFormInk,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete category',
                      onPressed: _busy ? null : _delete,
                      icon: const AppIcon(
                        AppIcons.trash2,
                        size: 20,
                        color: AppColors.portfolioFormStar,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(child: _body(c)),
          ],
        ),
      ),
    );
  }

  Widget _body(PortfolioCategory? c) {
    if (c == null) {
      if (_error == null) {
        return const Center(
          child: CircularProgressIndicator(color: AppColors.portfolioTeal),
        );
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: _error is PortfolioCategoryNotFoundException
              ? Text(
                  'This category no longer exists.',
                  style: AppText.body(
                    size: 14,
                    color: AppColors.portfolioFormMuted,
                  ),
                )
              : TextButton(
                  onPressed: _load,
                  child: const Text('Could not load. Retry'),
                ),
        ),
      );
    }
    final count = c.photoCount;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        Text(
          c.title,
          style: AppText.heading(
            size: 28,
            weight: FontWeight.w700,
            color: AppColors.portfolioTeal,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$count ${count == 1 ? 'Photo' : 'Photos'}',
          style: AppText.body(size: 13, color: AppColors.portfolioFormMuted),
        ),
        const SizedBox(height: 16),
        if (_busy)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: LinearProgressIndicator(
              color: AppColors.portfolioTeal,
              backgroundColor: AppColors.portfolioTint,
            ),
          ),
        PortfolioUploadZone(onTap: _busy ? () {} : _addImages),
        const SizedBox(height: 14),
        if (count == 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'No images yet. Add the first one above.',
              textAlign: TextAlign.center,
              style: AppText.body(
                size: 13,
                color: AppColors.portfolioFormMuted,
              ),
            ),
          )
        else
          PortfolioImageGrid(
            count: count,
            imageAt: (i) => PortfolioThumb.url(c.photoUrls[i]),
            onRemove: (i) => _remove(c.photoUrls[i]),
          ),
      ],
    );
  }
}
