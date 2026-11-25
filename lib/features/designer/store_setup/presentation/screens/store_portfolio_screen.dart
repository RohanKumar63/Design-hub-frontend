import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/media/media_picker.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/fit_scroll.dart';
import '../../../common/presentation/widgets/designer_field.dart';
import '../../../content/domain/content_models.dart' show LocalMedia;
import '../../../portfolio/domain/designer_portfolio.dart'
    show maxPortfolioTitle;
import '../../../portfolio/presentation/widgets/portfolio_dialogs.dart'
    show pickPortfolioImages;
import '../../../portfolio/presentation/widgets/portfolio_image_widgets.dart';
import '../../data/store_setup_draft_store.dart';
import '../../domain/store_setup_models.dart';
import '../widgets/store_setup_widgets.dart';

/// Form state for one portfolio category block.
class _CategoryForm {
  _CategoryForm(String title, [List<PickedImage> images = const []])
    : name = TextEditingController(text: title),
      images = List.of(images);

  final TextEditingController name;
  final List<PickedImage> images;
  String? nameError;
  String? imagesError;

  void dispose() => name.dispose();
}

/// DESIGNER section: store setup, step 3 "Portfolio" (Figma 56:4). Works
/// like Add New Portfolio: one or more categories, each with a name and
/// its images. The portfolio shows the designer's dresses and designs
/// only; it is not used for the profile or the banner.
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

  /// What was typed before (Previous then Next, or the app was closed),
  /// else one category named like the store.
  late final List<_CategoryForm> _forms = () {
    final saved = StoreSetupDraftStore.portfolio.isNotEmpty
        ? StoreSetupDraftStore.portfolio
        : widget.draft.portfolio;
    return saved.isEmpty
        ? [_CategoryForm(widget.draft.basicInfo?.category ?? '')]
        : [for (final c in saved) _CategoryForm(c.title, c.images)];
  }();

  @override
  void initState() {
    super.initState();
    _forms.forEach(_listen);
  }

  void _listen(_CategoryForm form) => form.name.addListener(_remember);

  void _remember() {
    StoreSetupDraftStore.portfolio = [
      for (final f in _forms)
        PortfolioDraft(title: f.name.text, images: List.of(f.images)),
    ];
    StoreSetupDraftStore.changed();
  }

  @override
  void dispose() {
    for (final f in _forms) {
      f.dispose();
    }
    super.dispose();
  }

  void _addCategory() {
    final form = _CategoryForm('');
    _listen(form);
    setState(() => _forms.add(form));
    _remember();
  }

  void _removeCategory(_CategoryForm form) {
    setState(() {
      if (_forms.length == 1) {
        form
          ..name.clear()
          ..images.clear()
          ..nameError = null
          ..imagesError = null;
      } else {
        _forms.remove(form);
        form.dispose();
      }
    });
    _remember();
  }

  Future<void> _addImages(_CategoryForm form) async {
    final picked = await pickPortfolioImages(context, widget.picker);
    if (picked.isEmpty || !mounted) return;
    setState(() {
      form.images.addAll(picked.map((m) => m.image));
      form.imagesError = null;
    });
    _remember();
  }

  bool _validate() {
    final seen = <String>{};
    for (final f in _forms) {
      final name = f.name.text.trim();
      f.nameError = name.isEmpty
          ? 'Enter a category name'
          : !seen.add(name.toLowerCase())
          ? 'You already have this category'
          : null;
      f.imagesError = f.images.isEmpty ? 'Add at least one image' : null;
    }
    setState(() {});
    return _forms.every((f) => f.nameError == null && f.imagesError == null);
  }

  void _next() {
    if (!_validate()) return;
    context.push(
      AppRoutes.storePreview,
      extra: widget.draft.copyWith(
        portfolio: [
          for (final f in _forms)
            PortfolioDraft(
              title: f.name.text.trim(),
              images: List.of(f.images),
            ),
        ],
      ),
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
              ),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 10,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CardHeader(ink: _look.ink, onAdd: _addCategory),
                    for (final form in _forms) ...[
                      const SizedBox(height: 20),
                      _CategoryBlock(
                        form: form,
                        onChanged: () => setState(() {}),
                        onAddImages: () => _addImages(form),
                        onRemoveImage: (i) {
                          setState(() => form.images.removeAt(i));
                          _remember();
                        },
                        onRemove: () => _removeCategory(form),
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

class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.ink, required this.onAdd});

  final Color ink;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add Collection',
                style: AppText.heading(
                  size: 22,
                  weight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Create categories and add their images.',
                style: AppText.body(
                  size: 13,
                  weight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onAdd,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppIcon(
                    AppIcons.plus,
                    size: 12,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Add Category',
                    style: AppText.body(
                      size: 12,
                      weight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One category: name and images, as on Add New Portfolio.
class _CategoryBlock extends StatelessWidget {
  const _CategoryBlock({
    required this.form,
    required this.onChanged,
    required this.onAddImages,
    required this.onRemoveImage,
    required this.onRemove,
  });

  final _CategoryForm form;
  final VoidCallback onChanged;
  final VoidCallback onAddImages;
  final ValueChanged<int> onRemoveImage;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final style = DesignerFieldStyle.portfolioForm;
    final count = form.images.length;
    final muted = AppText.body(size: 11, color: AppColors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DesignerField(
                label: 'Category',
                hint: 'e.g. Bridal Wear',
                controller: form.name,
                style: style,
                isRequired: true,
                iconAsset: AppIcons.layoutGrid,
                maxLength: maxPortfolioTitle,
                errorText: form.nameError,
                onChanged: (_) {
                  if (form.nameError == null) return;
                  form.nameError = null;
                  onChanged();
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FieldLabel(
                      'Images',
                      style: style.labelStyle,
                      isRequired: true,
                      asteriskColor: style.asteriskColor,
                    ),
                  ),
                  if (count > 0) Text('$count selected', style: muted),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Add as many as you like. JPG or PNG, max 5 MB each.',
                style: muted,
              ),
              const SizedBox(height: 10),
              PortfolioUploadZone(onTap: onAddImages),
              if (form.imagesError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    form.imagesError!,
                    style: AppText.body(size: 11.5, color: AppColors.error),
                  ),
                ),
              if (count > 0) ...[
                const SizedBox(height: 12),
                PortfolioImageGrid(
                  count: count,
                  imageAt: (i) =>
                      PortfolioThumb.draft(LocalMedia(form.images[i])),
                  onRemove: onRemoveImage,
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: onRemove,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppIcon(
                      AppIcons.trash2,
                      size: 16,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Remove Category',
                      style: AppText.body(
                        size: 13,
                        weight: FontWeight.w600,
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
        color: AppColors.primaryLight,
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
              color: AppColors.primary,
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
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Upload high-quality images that represent your unique style '
                  'and skills. This helps attract more clients.',
                  style: AppText.body(
                    size: 11,
                    color: AppColors.textSecondary,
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
