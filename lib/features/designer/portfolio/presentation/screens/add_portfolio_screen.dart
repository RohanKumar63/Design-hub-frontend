import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/media/media_picker.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../common/presentation/widgets/designer_field.dart';
import '../../../content/domain/content_models.dart';
import '../../../content/presentation/widgets/editor_widgets.dart'
    show confirmDiscard;
import '../../domain/designer_portfolio.dart';
import '../widgets/portfolio_dialogs.dart';
import '../widgets/portfolio_image_widgets.dart';

/// DESIGNER: new portfolio category. Only its name and its pictures (any
/// number). Pops 'saved'.
class AddPortfolioScreen extends StatefulWidget {
  const AddPortfolioScreen({
    super.key,
    this.repository,
    this.picker = const GalleryMediaPicker(),
  });

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerPortfolioRepository? repository;
  final MediaPicker picker;

  @override
  State<AddPortfolioScreen> createState() => _AddPortfolioScreenState();
}

class _AddPortfolioScreenState extends State<AddPortfolioScreen> {
  DesignerPortfolioRepository get _repository =>
      widget.repository ?? Services.instance.designerPortfolio;

  final _title = TextEditingController();
  List<LocalMedia> _images = [];
  bool _busy = false;
  bool _submitted = false;
  String? _nameTaken;

  bool get _dirty => _title.text.isNotEmpty || _images.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() => _nameTaken = null));
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  String? get _titleError {
    if (_nameTaken != null) return _nameTaken;
    if (!_submitted) return null;
    return _title.text.trim().isEmpty ? 'Enter a category name' : null;
  }

  Future<void> _addImages() async {
    final picked = await pickPortfolioImages(context, widget.picker);
    if (picked.isEmpty || !mounted) return;
    setState(() => _images = [..._images, ...picked]);
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final name = _title.text.trim();
    if (name.isEmpty) return;
    if (_images.isEmpty) return _toast('Add at least one image');
    setState(() => _busy = true);
    try {
      await _repository.createCategory(title: name, images: _images);
      if (mounted) context.pop('saved');
    } on DuplicateCategoryException {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _nameTaken = 'You already have this category. Open it to add images.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast('Could not save. Try again.');
    }
  }

  Future<void> _back() async {
    if (_dirty && !await confirmDiscard(context)) return;
    if (!mounted) return;
    context.canPop() ? context.pop() : context.go(AppRoutes.designerPortfolio);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final style = DesignerFieldStyle.portfolioForm;
    final count = _images.length;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: AppColors.portfolioPageBg,
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
                  child: TextButton.icon(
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
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  children: [
                    Text(
                      'Add to Portfolio',
                      style: AppText.heading(
                        size: 28,
                        weight: FontWeight.w700,
                        color: AppColors.portfolioTeal,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Create a category and add its images.',
                      style: AppText.body(
                        size: 13,
                        color: AppColors.portfolioFormMuted,
                      ),
                    ),
                    const SizedBox(height: 20),
                    DesignerField(
                      label: 'Category',
                      hint: 'e.g. Bridal Wear',
                      controller: _title,
                      style: style,
                      isRequired: true,
                      iconAsset: AppIcons.layoutGrid,
                      maxLength: maxPortfolioTitle,
                      errorText: _titleError,
                    ),
                    const SizedBox(height: 20),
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
                        if (count > 0)
                          Text(
                            '$count selected',
                            style: AppText.body(
                              size: 12,
                              color: AppColors.portfolioFormMuted,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Add as many as you like. JPG or PNG, max 5 MB each.',
                      style: AppText.body(
                        size: 11,
                        color: AppColors.portfolioFormMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    PortfolioUploadZone(onTap: _addImages),
                    if (count > 0) ...[
                      const SizedBox(height: 12),
                      PortfolioImageGrid(
                        count: count,
                        imageAt: (i) => PortfolioThumb.draft(_images[i]),
                        onRemove: (i) =>
                            setState(() => _images = [..._images]..removeAt(i)),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _busy ? null : _save,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 52),
                        backgroundColor: AppColors.portfolioTeal,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Save Category',
                              style: AppText.body(
                                size: 14,
                                weight: FontWeight.w700,
                                color: Colors.white,
                              ),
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
