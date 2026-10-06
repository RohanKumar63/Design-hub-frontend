import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/designer_config.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/media/media_picker.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/dashed_border.dart';
import '../../../../../core/widgets/fit_scroll.dart';
import '../../domain/store_setup_models.dart';
import '../widgets/store_setup_widgets.dart';

/// DESIGNER section: store setup, step 3 "Portfolio" (Figma 56:4).
class StorePortfolioScreen extends StatefulWidget {
  const StorePortfolioScreen({
    super.key,
    this.draft = const StoreSetupDraft(),
    this.picker = const GalleryMediaPicker(),
  });

  /// What was entered on the previous steps.
  final StoreSetupDraft draft;
  final MediaPicker picker;

  @override
  State<StorePortfolioScreen> createState() => _StorePortfolioScreenState();
}

class _StorePortfolioScreenState extends State<StorePortfolioScreen> {
  static const _look = StoreSetupLook.portfolio;
  static const _max = DesignerConfig.maxPortfolioImages;

  late final List<PickedImage> _images = List.of(widget.draft.portfolio);
  bool _reordering = false;
  String? _error;

  void _snack(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _chooseFiles() async {
    final room = _max - _images.length;
    if (room <= 0) {
      _snack('You can upload up to $_max images.');
      return;
    }
    try {
      final picked = await widget.picker.pickImages(limit: room);
      if (!mounted || picked.isEmpty) return;
      var tooBig = 0;
      final accepted = <PickedImage>[];
      for (final image in picked) {
        if (image.sizeInBytes > DesignerConfig.maxImageBytes) {
          tooBig++;
        } else if (accepted.length < room) {
          accepted.add(image);
        }
      }
      setState(() {
        _images.addAll(accepted);
        if (_images.isNotEmpty) _error = null;
      });
      if (tooBig > 0) {
        _snack(
          '$tooBig image${tooBig == 1 ? '' : 's'} skipped: '
          'max ${DesignerConfig.maxImageBytes ~/ (1024 * 1024)}MB each.',
        );
      }
    } catch (_) {
      if (mounted) _snack('Could not open your gallery.');
    }
  }

  void _remove(int index) => setState(() {
    _images.removeAt(index);
    if (_images.length < 2) _reordering = false;
  });

  void _reorder(int oldIndex, int newIndex) => setState(() {
    _images.insert(newIndex, _images.removeAt(oldIndex));
  });

  void _next() {
    if (_images.isEmpty) {
      setState(() => _error = 'Add at least one image to continue');
      return;
    }
    context.push(
      AppRoutes.storePreview,
      extra: widget.draft.copyWith(portfolio: List.of(_images)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _look.background,
      body: SafeArea(
        child: FitScroll(
          padding: const EdgeInsets.only(bottom: 32),
          child: Column(
            children: [
              StoreSetupHeader(
                look: _look,
                subtitle: 'Showcase your best work and let clients see your creativity.',
                currentStep: 2,
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.storeBasicInfo),
                // TODO(confirm): where skipping store setup should lead.
                onSkip: () => context.go(AppRoutes.designerHome),
              ),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add Portfolio',
                      style: AppText.heading(
                        size: 22,
                        weight: FontWeight.w700,
                        color: _look.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Upload your best designs, collections or past work.',
                      style: AppText.body(
                        size: 13,
                        weight: FontWeight.w500,
                        color: _look.muted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _Dropzone(onChoose: _chooseFiles, hasError: _error != null),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, left: 4),
                        child: Text(
                          _error!,
                          style: AppText.body(
                            size: 11.5,
                            color: AppColors.errorRed,
                          ),
                        ),
                      ),
                    if (_images.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      _UploadedHeader(
                        count: _images.length,
                        max: _max,
                        canReorder: _images.length > 1,
                        reordering: _reordering,
                        onToggleReorder: () =>
                            setState(() => _reordering = !_reordering),
                      ),
                      const SizedBox(height: 12),
                      if (_reordering)
                        _ReorderRow(images: _images, onReorder: _reorder)
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (var i = 0; i < _images.length; i++)
                              _Thumbnail(
                                image: _images[i],
                                onRemove: () => _remove(i),
                              ),
                            if (_images.length < _max)
                              _AddMoreSlot(onTap: _chooseFiles),
                          ],
                        ),
                    ],
                    const SizedBox(height: 20),
                    const _TipCard(),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: StoreSetupFooterButton(
                        label: 'Previous',
                        leadingIcon: AppIcons.arrowLeft,
                        outlined: true,
                        color: _look.ink,
                        fontSize: 15,
                        onTap: () => context.canPop()
                            ? context.pop()
                            : context.go(AppRoutes.storeServices),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: StoreSetupFooterButton(
                        label: 'Next: Store Preview',
                        trailingIcon: AppIcons.arrowRight,
                        color: _look.ink,
                        onTap: _next,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dropzone extends StatelessWidget {
  const _Dropzone({required this.onChoose, required this.hasError});

  final VoidCallback onChoose;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final maxMb = DesignerConfig.maxImageBytes ~/ (1024 * 1024);
    return GestureDetector(
      onTap: onChoose,
      behavior: HitTestBehavior.opaque,
      child: DashedBorder(
        color: hasError ? AppColors.errorRed : AppColors.dropzoneBorder,
        radius: 16,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.chipMoss,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: AppIcon(
                    AppIcons.imagePlus,
                    size: 24,
                    color: AppColors.pineInk,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Upload Portfolio Images',
                textAlign: TextAlign.center,
                style: AppText.body(
                  size: 14,
                  weight: FontWeight.w700,
                  color: AppColors.pineInk,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Drag & drop your images here or tap to browse',
                textAlign: TextAlign.center,
                style: AppText.body(size: 12, color: AppColors.graySage),
              ),
              const SizedBox(height: 12),
              Material(
                color: AppColors.pineInk,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: onChoose,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Text(
                      'Choose Files',
                      style: AppText.body(
                        size: 13,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'JPG, PNG (Max ${maxMb}MB each) • '
                'You can upload up to ${DesignerConfig.maxPortfolioImages} images',
                textAlign: TextAlign.center,
                style: AppText.body(
                  size: 10,
                  weight: FontWeight.w500,
                  color: AppColors.stepGreyText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UploadedHeader extends StatelessWidget {
  const _UploadedHeader({
    required this.count,
    required this.max,
    required this.canReorder,
    required this.reordering,
    required this.onToggleReorder,
  });

  final int count;
  final int max;
  final bool canReorder;
  final bool reordering;
  final VoidCallback onToggleReorder;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text.rich(
          TextSpan(
            text: 'Uploaded Images ',
            style: AppText.body(
              size: 14,
              weight: FontWeight.w700,
              color: AppColors.pineInk,
            ),
            children: [
              TextSpan(
                text: '($count/$max)',
                style: AppText.body(size: 14, color: AppColors.graySage),
              ),
            ],
          ),
        ),
        if (canReorder)
          InkWell(
            onTap: onToggleReorder,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(
                    reordering ? AppIcons.check : AppIcons.menu,
                    size: 14,
                    color: AppColors.pineInk,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    reordering ? 'Done' : 'Reorder',
                    style: AppText.body(
                      size: 12,
                      weight: FontWeight.w600,
                      color: AppColors.pineInk,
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

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.image, this.onRemove});

  final PickedImage image;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
      height: 100,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                image.bytes,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: AppColors.chipMoss),
              ),
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: 0,
              right: 0,
              child: Semantics(
                button: true,
                label: 'Remove image',
                child: GestureDetector(
                  onTap: onRemove,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 2,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: AppIcon(
                          AppIcons.circleX,
                          size: 14,
                          color: AppColors.pineInk,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AddMoreSlot extends StatelessWidget {
  const _AddMoreSlot({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 76,
        height: 100,
        child: DashedBorder(
          color: AppColors.dropzoneBorder,
          radius: 12,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppIcon(
                  AppIcons.plus,
                  size: 16,
                  color: AppColors.pineInk,
                ),
                const SizedBox(height: 4),
                Text(
                  'Add More',
                  style: AppText.body(
                    size: 10,
                    weight: FontWeight.w600,
                    color: AppColors.pineInk,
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

/// Drag to reorder; the first image becomes the store cover.
class _ReorderRow extends StatelessWidget {
  const _ReorderRow({required this.images, required this.onReorder});

  final List<PickedImage> images;

  /// `newIndex` is already adjusted for the removed item.
  final void Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 100,
          child: ReorderableListView.builder(
            scrollDirection: Axis.horizontal,
            buildDefaultDragHandles: false,
            itemCount: images.length,
            onReorderItem: onReorder,
            itemBuilder: (context, i) => Padding(
              key: ObjectKey(images[i]),
              padding: const EdgeInsets.only(right: 8),
              child: ReorderableDragStartListener(
                index: i,
                child: _Thumbnail(image: images[i]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Drag to reorder. The first image is used as your store cover.',
          style: AppText.body(size: 11, color: AppColors.graySage),
        ),
      ],
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.chipMoss,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: AppIcon(
              AppIcons.lightbulb,
              size: 16,
              color: AppColors.pineInk,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tip',
                  style: AppText.body(
                    size: 12,
                    weight: FontWeight.w700,
                    color: AppColors.pineInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Upload high-quality images that represent your unique style '
                  'and skills. This helps attract more clients.',
                  style: AppText.body(
                    size: 11,
                    color: AppColors.graySage,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
