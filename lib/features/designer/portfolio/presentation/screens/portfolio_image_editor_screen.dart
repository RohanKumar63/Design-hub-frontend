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
import '../../../../../core/widgets/option_picker.dart';
import '../../../account/presentation/widgets/settings_widgets.dart';
import '../../../common/presentation/widgets/designer_field.dart';
import '../../../content/domain/content_models.dart';
import '../../../content/presentation/widgets/editor_widgets.dart'
    show DraftMediaImage, confirmDiscard;
import '../../domain/designer_portfolio.dart';

/// DESIGNER: Edit Portfolio Image (Figma 108:4), also used to add one.
/// [imageId] `null` adds. Pops 'saved' or 'deleted'.
class PortfolioImageEditorScreen extends StatefulWidget {
  const PortfolioImageEditorScreen({
    super.key,
    this.imageId,
    this.repository,
    this.picker = const GalleryMediaPicker(),
  });

  final String? imageId;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerPortfolioRepository? repository;
  final MediaPicker picker;

  @override
  State<PortfolioImageEditorScreen> createState() =>
      _PortfolioImageEditorScreenState();
}

class _PortfolioImageEditorScreenState
    extends State<PortfolioImageEditorScreen> {
  DesignerPortfolioRepository get _repository =>
      widget.repository ?? Services.instance.designerPortfolio;

  bool get _isEdit => widget.imageId != null;

  late final Future<void> _ready = _load();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _category = TextEditingController();
  List<PortfolioCategory> _categories = const [];
  String? _categoryId;
  DraftMedia? _image;
  List<String> _tags = [];
  int _position = 1;

  /// Highest allowed position (portfolio size, +1 when adding).
  int _maxPosition = 1;
  bool _visible = true;
  bool _busy = false;
  bool _dirty = false;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    for (final c in [_title, _description]) {
      c.addListener(() {
        if (!_dirty) setState(() => _dirty = true);
      });
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _category.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final (categories, all) = await (
      _repository.loadCategories(),
      _repository.loadPortfolio(),
    ).wait;
    _categories = categories;
    if (_isEdit) {
      final image = all.firstWhere(
        (i) => i.id == widget.imageId,
        orElse: () => throw PortfolioImageNotFoundException(widget.imageId!),
      );
      _title.text = image.title;
      _description.text = image.description;
      _categoryId = image.category.id;
      _category.text = image.category.label;
      _image = image.imageUrl == null ? null : RemoteMedia(image.imageUrl!);
      _tags = [...image.tags];
      _position = image.position;
      _visible = image.visible;
      _maxPosition = all.length;
    } else {
      if (all.length >= maxPortfolioImages) {
        throw const PortfolioFullException();
      }
      _position = all.length + 1;
      _maxPosition = all.length + 1;
    }
    _dirty = false;
  }

  void _change(VoidCallback update) => setState(() {
    update();
    _dirty = true;
  });

  // ---- Validation ----

  String? get _titleError =>
      _title.text.trim().isEmpty ? 'Enter a title' : null;
  String? get _categoryError =>
      _categoryId == null ? 'Choose a category' : null;
  String? get _descriptionError =>
      _description.text.trim().isEmpty ? 'Add a description' : null;
  String? _show(String? e) => _submitted ? e : null;

  // ---- Actions ----

  Future<void> _pickImage() async {
    final picked = await widget.picker.pickImages(limit: 1);
    if (picked.isEmpty || !mounted) return;
    if (picked.first.sizeInBytes > 5 * 1024 * 1024) {
      return _toast('Choose an image under 5 MB');
    }
    _change(() => _image = LocalMedia(picked.first));
  }

  Future<void> _pickCategory() async {
    final choice = await showOptionPicker(
      context,
      title: 'Category',
      options: [for (final c in _categories) c.label],
      selected: _category.text.isEmpty ? null : _category.text,
    );
    if (choice == null) return;
    final category = _categories.firstWhere((c) => c.label == choice);
    _change(() {
      _categoryId = category.id;
      _category.text = category.label;
    });
  }

  Future<void> _addTag() async {
    final controller = TextEditingController();
    final tag = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Tag'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 24,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'e.g. Wedding'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    controller.dispose();
    final clean = tag?.trim() ?? '';
    if (clean.isEmpty) return;
    final exists = _tags.any((t) => t.toLowerCase() == clean.toLowerCase());
    if (!exists) _change(() => _tags = [..._tags, clean]);
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final image = _image;
    if (image == null) return _toast('Choose an image first');
    if ([
      _titleError,
      _categoryError,
      _descriptionError,
    ].any((e) => e != null)) {
      return _toast('Please fill in the required fields.');
    }
    setState(() => _busy = true);
    final draft = PortfolioImageDraft(
      image: image,
      title: _title.text.trim(),
      categoryId: _categoryId!,
      description: _description.text.trim(),
      position: _position,
      tags: _tags,
      visible: _visible,
    );
    try {
      if (_isEdit) {
        await _repository.updateImage(widget.imageId!, draft);
      } else {
        await _repository.createImage(draft);
      }
      if (mounted) context.pop('saved');
    } on PortfolioFullException {
      if (mounted) {
        setState(() => _busy = false);
        _toast('Your portfolio is full ($maxPortfolioImages images).');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast('Could not save. Try again.');
    }
  }

  Future<void> _delete() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete this image?',
      message: 'It will be removed from your portfolio.',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await _repository.deleteImage(widget.imageId!);
      if (mounted) context.pop('deleted');
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast('Could not delete. Try again.');
    }
  }

  Future<void> _more() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const AppIcon(AppIcons.image, size: 20),
              title: const Text('Change image'),
              onTap: () => Navigator.pop(sheet, 'image'),
            ),
            if (_isEdit)
              ListTile(
                leading: const AppIcon(
                  AppIcons.trash2,
                  size: 20,
                  color: AppColors.portfolioFormStar,
                ),
                title: const Text('Delete image'),
                onTap: () => Navigator.pop(sheet, 'delete'),
              ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'image') await _pickImage();
    if (action == 'delete') await _delete();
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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: _back,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.portfolioTeal,
                      ),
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
                    IconButton(
                      tooltip: 'More options',
                      onPressed: _more,
                      icon: const AppIcon(
                        AppIcons.ellipsisVertical,
                        size: 22,
                        color: AppColors.portfolioFormInk,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<void>(
                  future: _ready,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.portfolioTeal,
                        ),
                      );
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            switch (snapshot.error) {
                              PortfolioFullException() =>
                                'Your portfolio is full '
                                    '($maxPortfolioImages images). Delete one '
                                    'to add another.',
                              PortfolioImageNotFoundException() =>
                                'This image no longer exists.',
                              _ => 'Could not load the image.',
                            },
                            textAlign: TextAlign.center,
                            style: AppText.body(
                              size: 14,
                              color: AppColors.portfolioFormMuted,
                            ),
                          ),
                        ),
                      );
                    }
                    return _form();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _form() {
    final style = DesignerFieldStyle.portfolioForm;
    final muted = AppText.body(size: 12, color: AppColors.portfolioFormMuted);
    final section = AppText.body(
      size: 14,
      weight: FontWeight.w700,
      color: AppColors.portfolioFormInk,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        Text(
          _isEdit ? 'Edit Portfolio Image' : 'Add Portfolio Image',
          style: AppText.heading(
            size: 28,
            weight: FontWeight.w700,
            color: AppColors.portfolioTeal,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _isEdit
              ? 'Update the details of your portfolio image.'
              : 'Add a picture of your work to your portfolio.',
          style: AppText.body(size: 13, color: AppColors.portfolioFormMuted),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ImageBox(
              image: _image,
              onChange: _pickImage,
              onDelete: _isEdit ? _delete : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DesignerField(
                    label: 'Image Title',
                    hint: 'e.g. Bridal Lehenga',
                    controller: _title,
                    style: style,
                    isRequired: true,
                    maxLength: maxPortfolioTitle,
                    errorText: _show(_titleError),
                  ),
                  FieldCounter(
                    controller: _title,
                    max: maxPortfolioTitle,
                    color: AppColors.portfolioFormMuted,
                  ),
                  const SizedBox(height: 6),
                  DesignerField(
                    label: 'Category',
                    hint: 'Select',
                    controller: _category,
                    style: style,
                    isRequired: true,
                    onTap: _pickCategory,
                    showChevron: true,
                    errorText: _show(_categoryError),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DesignerTextArea(
          label: 'Description',
          hint: 'What makes this piece special?',
          controller: _description,
          style: style,
          isRequired: true,
          maxLength: maxPortfolioDescription,
          minHeight: 100,
          errorText: _show(_descriptionError),
        ),
        const SizedBox(height: 16),
        Text('Tags (Optional)', style: section),
        const SizedBox(height: 2),
        Text('Add relevant tags to help clients find your work.', style: muted),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in _tags)
              _TagChip(
                label: t,
                onRemove: () =>
                    _change(() => _tags = _tags.where((x) => x != t).toList()),
              ),
            _AddTagChip(onTap: _addTag),
          ],
        ),
        const SizedBox(height: 16),
        Text('Display Order', style: section),
        const SizedBox(height: 6),
        Text('Set the position of this image in your portfolio.', style: muted),
        const SizedBox(height: 6),
        _OrderStepper(
          value: _position,
          max: _maxPosition,
          onChanged: (v) => _change(() => _position = v),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.portfolioTint,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: AppIcon(
                    AppIcons.eye,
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
                      'Show in Portfolio',
                      style: AppText.body(
                        size: 13,
                        weight: FontWeight.w700,
                        color: AppColors.portfolioTeal,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _visible
                          ? 'Make this image visible to clients.'
                          : 'Hidden: only you can see it.',
                      style: AppText.body(
                        size: 11,
                        color: AppColors.portfolioToggleSub,
                      ),
                    ),
                  ],
                ),
              ),
              SettingsSwitch(
                value: _visible,
                onChanged: (v) => _change(() => _visible = v),
                label: 'Show in Portfolio',
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            if (_isEdit) ...[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _delete,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    foregroundColor: AppColors.portfolioFormStar,
                    side: const BorderSide(color: AppColors.portfolioFormStar),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const AppIcon(
                    AppIcons.trash2,
                    size: 16,
                    color: AppColors.portfolioFormStar,
                  ),
                  label: Text(
                    'Delete Image',
                    style: AppText.body(
                      size: 14,
                      weight: FontWeight.w700,
                      color: AppColors.portfolioFormStar,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: FilledButton(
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
                        _isEdit ? 'Save Changes' : 'Add to Portfolio',
                        style: AppText.body(
                          size: 14,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 153 × 202 picture with a delete badge and "Change Image".
class _ImageBox extends StatelessWidget {
  const _ImageBox({
    required this.image,
    required this.onChange,
    required this.onDelete,
  });

  final DraftMedia? image;
  final VoidCallback onChange;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 150,
        height: 202,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image != null)
              DraftMediaImage(image)
            else
              Semantics(
                button: true,
                label: 'Choose image',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: onChange,
                  child: Container(
                    color: AppColors.portfolioTint,
                    child: const Center(
                      child: AppIcon(
                        AppIcons.imagePlus,
                        size: 32,
                        color: AppColors.portfolioTeal,
                      ),
                    ),
                  ),
                ),
              ),
            if (onDelete != null)
              Positioned(
                top: 10,
                right: 10,
                child: Semantics(
                  button: true,
                  label: 'Delete image',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: onDelete,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Colors.black12, blurRadius: 3),
                        ],
                      ),
                      child: const Center(
                        child: AppIcon(
                          AppIcons.trash2,
                          size: 16,
                          color: AppColors.portfolioFormStar,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 12,
              child: Center(
                child: Semantics(
                  button: true,
                  label: image == null ? 'Choose image' : 'Change Image',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: onChange,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppIcon(
                            AppIcons.image,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            image == null ? 'Choose Image' : 'Change Image',
                            style: AppText.body(
                              size: 12,
                              weight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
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

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 7, 8, 7),
      decoration: BoxDecoration(
        color: AppColors.portfolioTint,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppText.body(
              size: 13,
              weight: FontWeight.w500,
              color: AppColors.portfolioTeal,
            ),
          ),
          const SizedBox(width: 6),
          Semantics(
            button: true,
            label: 'Remove $label',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onRemove,
              child: const AppIcon(
                AppIcons.circleX,
                size: 14,
                color: AppColors.portfolioTeal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddTagChip extends StatelessWidget {
  const _AddTagChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add Tag',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: AppColors.portfolioFormLine),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIcon(
                AppIcons.plus,
                size: 14,
                color: AppColors.portfolioFormMuted,
              ),
              const SizedBox(width: 6),
              Text(
                'Add Tag',
                style: AppText.body(
                  size: 13,
                  weight: FontWeight.w600,
                  color: AppColors.portfolioFormMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Number box with up / down arrows (1 … [max]).
class _OrderStepper extends StatelessWidget {
  const _OrderStepper({
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget arrow(String icon, String label, int? next) => Semantics(
      button: true,
      enabled: next != null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: next == null ? null : () => onChanged(next),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          child: AppIcon(
            icon,
            size: 14,
            color: next == null
                ? AppColors.portfolioFormLine
                : AppColors.portfolioFormInk,
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.portfolioFormLine),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$value',
              style: AppText.body(
                size: 14,
                weight: FontWeight.w600,
                color: AppColors.portfolioFormInk,
              ),
            ),
          ),
          Column(
            children: [
              arrow(
                AppIcons.chevronUp,
                'Move earlier',
                value > 1 ? value - 1 : null,
              ),
              arrow(
                AppIcons.chevronDown,
                'Move later',
                value < max ? value + 1 : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
