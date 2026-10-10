import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/confirm_dialog.dart';
import '../../../../../core/widgets/dashed_border.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../domain/designer_portfolio.dart';

/// DESIGNER Portfolio tab: their pictures (Figma 125:994). Tap a picture or
/// its pencil to edit, "…" for quick actions, long-press and drag to
/// reorder. Customers see the visible pictures in the store's Portfolio.
class MyPortfolioScreen extends StatefulWidget {
  const MyPortfolioScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerPortfolioRepository? repository;

  @override
  State<MyPortfolioScreen> createState() => _MyPortfolioScreenState();
}

class _MyPortfolioScreenState extends State<MyPortfolioScreen> {
  DesignerPortfolioRepository get _repository =>
      widget.repository ?? Services.instance.designerPortfolio;

  List<PortfolioImage> _images = const [];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final images = await _repository.loadPortfolio();
      if (mounted) setState(() => _images = images);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _isFull => _images.length >= maxPortfolioImages;

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _add() async {
    if (_isFull) {
      return _toast('Your portfolio is full ($maxPortfolioImages images).');
    }
    final saved = await context.push<Object?>(AppRoutes.designerPortfolioNew);
    if (saved != null && mounted) {
      await _load();
      _toast('Image added to your portfolio');
    }
  }

  Future<void> _edit(PortfolioImage image) async {
    final result = await context.push<Object?>(
      AppRoutes.designerPortfolioEdit(image.id),
    );
    if (result != null && mounted) {
      await _load();
      _toast(result == 'deleted' ? 'Image deleted' : 'Image updated');
    }
  }

  Future<void> _run(Future<void> Function() call, String done) async {
    try {
      await call();
      if (!mounted) return;
      await _load();
      _toast(done);
    } catch (_) {
      if (mounted) _toast('Could not update. Try again.');
    }
  }

  Future<void> _menu(PortfolioImage image) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SheetRow(
                icon: AppIcons.pencil,
                label: 'Edit details',
                onTap: () => Navigator.pop(sheet, 'edit'),
              ),
              _SheetRow(
                icon: image.visible ? AppIcons.eyeOff : AppIcons.eye,
                label: image.visible
                    ? 'Hide from clients'
                    : 'Show in portfolio',
                onTap: () => Navigator.pop(sheet, 'visibility'),
              ),
              if (image.position > 1)
                _SheetRow(
                  icon: AppIcons.chevronUp,
                  label: 'Move up',
                  onTap: () => Navigator.pop(sheet, 'up'),
                ),
              if (image.position < _images.length)
                _SheetRow(
                  icon: AppIcons.chevronDown,
                  label: 'Move down',
                  onTap: () => Navigator.pop(sheet, 'down'),
                ),
              _SheetRow(
                icon: AppIcons.trash2,
                label: 'Delete image',
                color: AppColors.portfolioFormStar,
                onTap: () => Navigator.pop(sheet, 'delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'edit':
        await _edit(image);
      case 'visibility':
        await _run(
          () => _repository.setVisible(image.id, visible: !image.visible),
          image.visible ? 'Hidden from clients' : 'Visible to clients',
        );
      case 'up':
        await _run(
          () => _repository.moveImage(image.id, image.position - 1),
          'Moved up',
        );
      case 'down':
        await _run(
          () => _repository.moveImage(image.id, image.position + 1),
          'Moved down',
        );
      case 'delete':
        final ok = await showConfirmDialog(
          context,
          title: 'Delete this image?',
          message: 'It will be removed from your portfolio.',
          confirmLabel: 'Delete',
          cancelLabel: 'Cancel',
          destructive: true,
        );
        if (ok && mounted) {
          await _run(() => _repository.deleteImage(image.id), 'Image deleted');
        }
    }
  }

  /// Drag-and-drop: optimistic, then saved; reloads on failure.
  Future<void> _drop(String draggedId, int position) async {
    final from = _images.indexWhere((i) => i.id == draggedId);
    if (from < 0 || from == position - 1) return;
    setState(() {
      final list = [..._images];
      final item = list.removeAt(from);
      list.insert(position - 1, item);
      _images = list;
    });
    try {
      await _repository.moveImage(draggedId, position);
    } catch (_) {
      if (mounted) _toast('Could not reorder. Try again.');
    }
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.portfolioPageBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DesignerTopBar(
              leading: DesignerBackLink(
                onTap: () => context.go(AppRoutes.designerHome),
                color: AppColors.portfolioTeal,
              ),
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
              avatarSize: 32,
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.portfolioTeal,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    designerNavClearance(context),
                  ),
                  children: [
                    _Header(onAdd: _add),
                    const SizedBox(height: 18),
                    _UploadInfo(count: _images.length),
                    const SizedBox(height: 16),
                    if (_loading && _images.isEmpty)
                      const DesignerLoading(color: AppColors.portfolioTeal)
                    else if (_failed && _images.isEmpty)
                      DesignerMessage(
                        text: 'Could not load your portfolio.',
                        actionLabel: 'Retry',
                        onAction: _load,
                        color: AppColors.portfolioTeal,
                      )
                    else
                      _Grid(
                        images: _images,
                        canAdd: !_isFull,
                        onOpen: _edit,
                        onMenu: _menu,
                        onAdd: _add,
                        onDrop: _drop,
                      ),
                    const SizedBox(height: 18),
                    const _Tips(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Portfolio',
                style: AppText.heading(
                  size: 30,
                  weight: FontWeight.w700,
                  color: AppColors.portfolioTeal,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Showcase your best work and attract more clients.',
                style: AppText.body(
                  size: 13,
                  color: AppColors.portfolioFormMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        FilledButton.icon(
          onPressed: onAdd,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.portfolioTeal,
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const AppIcon(AppIcons.plus, size: 16, color: Colors.white),
          label: Text(
            'Add New',
            style: AppText.body(
              size: 13,
              weight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

class _UploadInfo extends StatelessWidget {
  const _UploadInfo({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.portfolioTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.portfolioFormLine),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Center(
              child: AppIcon(
                AppIcons.image,
                size: 18,
                color: AppColors.portfolioTeal,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Upload high-quality images of your designs',
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w700,
                    color: AppColors.portfolioFormInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'JPG or PNG. Maximum 5 MB per image. You can upload up to '
                  '$maxPortfolioImages images.',
                  style: AppText.body(
                    size: 11,
                    color: AppColors.portfolioFormMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              Text(
                '$count/$maxPortfolioImages',
                style: AppText.heading(
                  size: 20,
                  weight: FontWeight.w700,
                  color: AppColors.portfolioFormInk,
                ),
              ),
              Text(
                'images',
                style: AppText.body(
                  size: 10,
                  color: AppColors.portfolioFormMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.images,
    required this.canAdd,
    required this.onOpen,
    required this.onMenu,
    required this.onAdd,
    required this.onDrop,
  });

  final List<PortfolioImage> images;
  final bool canAdd;
  final ValueChanged<PortfolioImage> onOpen;
  final ValueChanged<PortfolioImage> onMenu;
  final VoidCallback onAdd;
  final void Function(String id, int position) onDrop;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 96 / 134,
      ),
      itemCount: images.length + (canAdd ? 1 : 0),
      itemBuilder: (_, i) {
        if (i == images.length) return _AddTile(onTap: onAdd);
        final image = images[i];
        final tile = _ImageTile(
          image: image,
          onOpen: () => onOpen(image),
          onMenu: () => onMenu(image),
        );
        return DragTarget<String>(
          onWillAcceptWithDetails: (d) => d.data != image.id,
          onAcceptWithDetails: (d) => onDrop(d.data, image.position),
          builder: (context, candidates, _) => LongPressDraggable<String>(
            data: image.id,
            feedback: SizedBox(
              width: 96,
              height: 134,
              child: Opacity(opacity: 0.85, child: tile),
            ),
            childWhenDragging: Opacity(opacity: 0.3, child: tile),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: candidates.isEmpty
                    ? null
                    : Border.all(color: AppColors.portfolioTeal, width: 2),
              ),
              child: tile,
            ),
          ),
        );
      },
    );
  }
}

class _ImageTile extends StatelessWidget {
  const _ImageTile({
    required this.image,
    required this.onOpen,
    required this.onMenu,
  });

  final PortfolioImage image;
  final VoidCallback onOpen;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.portfolioFormLine),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Semantics(
                  button: true,
                  label: 'Edit ${image.title}',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: onOpen,
                    child: Opacity(
                      opacity: image.visible ? 1 : 0.45,
                      child: AppImage(image.imageUrl),
                    ),
                  ),
                ),
                const Positioned(
                  top: 6,
                  left: 4,
                  child: IgnorePointer(
                    child: AppIcon(
                      AppIcons.gripVertical,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
                Positioned(
                  top: 2,
                  right: 0,
                  child: Semantics(
                    button: true,
                    label: 'Options for ${image.title}',
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: onMenu,
                      behavior: HitTestBehavior.opaque,
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: AppIcon(
                          AppIcons.ellipsisVertical,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                if (!image.visible)
                  Positioned(
                    left: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Hidden',
                        style: AppText.body(size: 9, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 7, 4, 7),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      image.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 10,
                        weight: FontWeight.w700,
                        color: AppColors.portfolioFormInk,
                      ),
                    ),
                  ),
                  const AppIcon(
                    AppIcons.pencil,
                    size: 13,
                    color: AppColors.portfolioFormInk,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add More',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: DashedBorder(
          color: AppColors.portfolioFormMuted,
          radius: 14,
          fill: AppColors.portfolioPageBg,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(
                    color: AppColors.portfolioTeal,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: AppIcon(
                      AppIcons.plus,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Add More',
                  style: AppText.body(
                    size: 11,
                    weight: FontWeight.w700,
                    color: AppColors.portfolioFormInk,
                  ),
                ),
                Text(
                  'Up to $maxPortfolioImages images',
                  style: AppText.body(
                    size: 9,
                    color: AppColors.portfolioFormMuted,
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

class _Tips extends StatelessWidget {
  const _Tips();

  // Fixed help copy of the app, not backend data.
  static const _tips = [
    'Upload clear, high-quality images',
    'Show different types of designs',
    'Include close-up shots to highlight details',
    'Keep your portfolio updated regularly',
  ];

  @override
  Widget build(BuildContext context) {
    final body = AppText.body(size: 11, color: AppColors.portfolioFormInk);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.portfolioTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.portfolioFormLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: AppIcon(
                    AppIcons.lightbulb,
                    size: 16,
                    color: AppColors.portfolioTeal,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Tips for a Great Portfolio',
                style: AppText.body(
                  size: 13,
                  weight: FontWeight.w700,
                  color: AppColors.portfolioFormInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final tip in _tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: body),
                  Expanded(child: Text(tip, style: body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.portfolioFormInk,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: AppIcon(icon, size: 20, color: color),
      title: Text(
        label,
        style: AppText.body(size: 14, weight: FontWeight.w500, color: color),
      ),
      onTap: onTap,
    );
  }
}
