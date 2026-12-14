import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/network/api_json.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/media/media_picker.dart';
import '../../../../../core/moderation/content_filter.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/dashed_border.dart';
import '../../../../../core/widgets/option_picker.dart';
import '../../../account/presentation/widgets/settings_widgets.dart';
import '../../../common/presentation/widgets/designer_field.dart';
import '../../../content/domain/content_models.dart';
import '../../../content/presentation/widgets/editor_widgets.dart'
    show DraftMediaImage, confirmDiscard;
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../domain/designer_service.dart';

/// DESIGNER: Add New Service (Figma 125:811) and Edit Service in one form.
/// [serviceId] `null` adds; otherwise edits. Pops the saved service.
class ServiceFormScreen extends StatefulWidget {
  const ServiceFormScreen({
    super.key,
    this.serviceId,
    this.repository,
    this.picker = const GalleryMediaPicker(),
  });

  final String? serviceId;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerServiceRepository? repository;
  final MediaPicker picker;

  @override
  State<ServiceFormScreen> createState() => _ServiceFormScreenState();
}

class _ServiceFormScreenState extends State<ServiceFormScreen> {
  DesignerServiceRepository get _repository =>
      widget.repository ?? Services.instance.designerServices;

  bool get _isEdit => widget.serviceId != null;

  late final Future<void> _ready = _load();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _priceMax = TextEditingController();
  final _category = TextEditingController();
  final _delivery = TextEditingController();
  List<String> _categories = const [];
  List<DraftMedia> _images = [];
  bool _publish = true;
  bool _busy = false;
  bool _dirty = false;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    for (final c in [_title, _description, _price, _priceMax, _delivery]) {
      c.addListener(_markDirty);
    }
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _description,
      _price,
      _priceMax,
      _category,
      _delivery,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // Rebuilds on every edit so price / delivery errors appear while typing.
  void _markDirty() => setState(() => _dirty = true);

  Future<void> _load() async {
    final (categories, service) = await (
      _repository.loadCategories(),
      _isEdit
          ? _repository.loadService(widget.serviceId!)
          : Future<DesignerService?>.value(),
    ).wait;
    _categories = categories;
    if (service != null) {
      _title.text = service.title;
      _description.text = service.description;
      _price.text = service.price.round().toString();
      _priceMax.text = (service.priceMax ?? service.price).round().toString();
      _category.text = service.category;
      _delivery.text = service.deliveryDays.toString();
      _images = [for (final u in service.photoUrls) RemoteMedia(u)];
      _publish = service.status == ServiceStatus.active;
    }
    _dirty = false;
  }

  // ---- Validation (shown after the first Save tap) ----

  String? get _titleError => _title.text.trim().isEmpty
      ? 'Enter a new arrival title'
      : ContentFilter.validate(_title.text, fieldName: 'Title');
  String? get _categoryError =>
      _category.text.isEmpty ? 'Choose a category' : null;
  String? get _descriptionError => _description.text.trim().isEmpty
      ? 'Describe your new arrival'
      : ContentFilter.validate(_description.text, fieldName: 'Description');
  int? get _priceValue => int.tryParse(_price.text);
  String? get _priceError {
    final v = _priceValue;
    if (v == null || v <= 0) return 'Enter the starting price';
    if (v < minServicePrice) {
      return 'Price must be at least ${Formatters.rupees(minServicePrice)}';
    }
    return null;
  }

  int? get _priceMaxValue => int.tryParse(_priceMax.text);
  String? get _priceMaxError {
    final v = _priceMaxValue;
    if (v == null || v <= 0) return 'Enter the highest price';
    final min = _priceValue;
    if (min != null && v < min) return 'Must be at least the starting price';
    return null;
  }

  /// Like [_livePriceError]: only once the number is as long as the
  /// starting price, so it does not flash while typing.
  String? get _livePriceMaxError {
    final v = _priceMaxValue;
    return v != null && _priceMax.text.length >= _price.text.length
        ? _priceMaxError
        : null;
  }

  /// A full-length price below the minimum is wrong already; shorter ones may
  /// still be mid-typing, so those wait for the first Save.
  String? get _livePriceError {
    final v = _priceValue;
    return v != null && _price.text.length >= '$minServicePrice'.length
        ? _priceError
        : null;
  }

  int? get _days => int.tryParse(_delivery.text);
  String? get _daysError {
    final v = _days;
    if (v == null || v <= 0) return 'Enter the delivery time in days';
    if (v > maxDeliveryDays) {
      return 'Delivery can be at most $maxDeliveryDays days';
    }
    return null;
  }

  bool get _valid => [
    _titleError,
    _categoryError,
    _descriptionError,
    _priceError,
    _priceMaxError,
    _daysError,
  ].every((e) => e == null);

  String? _show(String? error) => _submitted ? error : null;

  // ---- Actions ----

  Future<void> _pickCategory() async {
    final choice = await showOptionPicker(
      context,
      title: 'Category',
      options: _categories,
      selected: _category.text.isEmpty ? null : _category.text,
    );
    if (choice == null) return;
    setState(() {
      _category.text = choice;
      _dirty = true;
    });
  }

  Future<void> _addImages() async {
    final room = maxServiceImages - _images.length;
    if (room <= 0) {
      return _toast('You can add up to $maxServiceImages images');
    }
    try {
      final picked = await widget.picker.pickImages(limit: room);
      if (picked.isEmpty || !mounted) return;
      final tooBig = picked.where((p) => p.sizeInBytes > 5 * 1024 * 1024);
      if (tooBig.isNotEmpty) _toast('Images over 5 MB were skipped');
      setState(() {
        _images = [
          ..._images,
          ...picked
              .where((p) => p.sizeInBytes <= 5 * 1024 * 1024)
              .take(room)
              .map(LocalMedia.new),
        ];
        _dirty = true;
      });
    } on MediaPickerException catch (e) {
      if (mounted) _toast(e.message);
    }
  }

  void _removeImage(int i) => setState(() {
    _images = [..._images]..removeAt(i);
    _dirty = true;
  });

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!_valid) return _toast('Please fill in the required fields.');
    setState(() => _busy = true);
    final draft = ServiceDraft(
      title: _title.text.trim(),
      category: _category.text,
      description: _description.text.trim(),
      price: int.parse(_price.text),
      priceMax: int.parse(_priceMax.text),
      deliveryDays: _days!,
      images: _images,
      publish: _publish,
    );
    try {
      final saved = _isEdit
          ? await _repository.updateService(widget.serviceId!, draft)
          : await _repository.createService(draft);
      if (mounted) context.pop(saved);
    } on ServiceLimitException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast(e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast(errorMessage(e, 'Could not save the new arrival. Try again.'));
    }
  }

  Future<void> _back() async {
    if (_dirty && !await confirmDiscard(context)) return;
    if (!mounted) return;
    context.canPop() ? context.pop() : context.go(AppRoutes.designerServices);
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
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              DesignerTopBar(
                leading: DesignerBackLink(
                  onTap: _back,
                  color: AppColors.primary,
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                avatarSize: 32,
              ),
              Expanded(
                child: FutureBuilder<void>(
                  future: _ready,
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
                        child: Text(
                          snapshot.error is ServiceNotFoundException
                              ? 'This new arrival no longer exists.'
                              : 'Could not load the new arrival.',
                          style: AppText.body(
                            size: 14,
                            color: AppColors.textSecondary,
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
    final style = DesignerFieldStyle.serviceForm;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      children: [
        Text(
          _isEdit ? 'Edit New Arrival' : 'Add New Arrival',
          style: AppText.heading(
            size: 30,
            weight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _isEdit
              ? 'Update the details clients see for this new arrival.'
              : 'Showcase your skills and reach more clients.',
          style: AppText.body(size: 14, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        DesignerField(
          label: 'New Arrival Title',
          hint: 'e.g. Bridal Lehenga Design',
          controller: _title,
          style: style,
          isRequired: true,
          maxLength: maxServiceTitle,
          errorText: _show(_titleError),
          textInputAction: TextInputAction.next,
        ),
        FieldCounter(
          controller: _title,
          max: maxServiceTitle,
          color: AppColors.textSecondary,
        ),
        const SizedBox(height: 12),
        DesignerField(
          label: 'Category',
          hint: 'Select Category',
          controller: _category,
          style: style,
          isRequired: true,
          iconAsset: AppIcons.layoutGrid,
          onTap: _pickCategory,
          showChevron: true,
          errorText: _show(_categoryError),
        ),
        const SizedBox(height: 20),
        DesignerTextArea(
          label: 'Description',
          hint:
              "Describe your collection, what's included, and what makes it "
              'special...',
          controller: _description,
          style: style,
          isRequired: true,
          maxLength: maxServiceDescription,
          errorText: _show(_descriptionError),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DesignerField(
                label: 'Price From (INR)',
                hint: 'e.g. 5000',
                controller: _price,
                style: style,
                isRequired: true,
                leadingText: '₹',
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 7,
                errorText: _show(_priceError) ?? _livePriceError,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DesignerField(
                label: 'Price Up To (INR)',
                hint: 'e.g. 12000',
                controller: _priceMax,
                style: style,
                isRequired: true,
                leadingText: '₹',
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 7,
                errorText: _show(_priceMaxError) ?? _livePriceMaxError,
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Text(
            'Clients see this range. Use the same amount twice for a fixed '
            'price.',
            style: AppText.body(size: 11, color: AppColors.textSecondary),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DesignerField(
                label: 'Delivery Time',
                hint: 'e.g. 7',
                controller: _delivery,
                style: style,
                isRequired: true,
                iconAsset: AppIcons.clock,
                trailingText: 'Days',
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 3,
                errorText: _show(_daysError),
              ),
            ),
            const SizedBox(width: 12),
            const Spacer(),
          ],
        ),
        const SizedBox(height: 24),
        _ImagesSection(
          images: _images,
          onAdd: _addImages,
          onRemove: _removeImage,
        ),
        const SizedBox(height: 20),
        _PublishCard(
          value: _publish,
          onChanged: (v) => setState(() {
            _publish = v;
            _dirty = true;
          }),
        ),
        const SizedBox(height: 24),
        _SaveButton(
          label: _isEdit ? 'Save Changes' : 'Save New Arrival',
          busy: _busy,
          onTap: _save,
        ),
      ],
    );
  }
}

class _ImagesSection extends StatelessWidget {
  const _ImagesSection({
    required this.images,
    required this.onAdd,
    required this.onRemove,
  });

  final List<DraftMedia> images;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final muted = AppText.body(size: 11, color: AppColors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: 'New Arrival Images ',
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  children: [
                    TextSpan(
                      text: '(Optional)',
                      style: AppText.body(
                        size: 14,
                        weight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Text(
              '${images.length}/$maxServiceImages uploaded',
              style: AppText.body(size: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Upload up to $maxServiceImages images. JPG or PNG. Max 5 MB each.',
          style: muted,
        ),
        const SizedBox(height: 10),
        Semantics(
          button: true,
          label: 'Tap to upload images',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: onAdd,
            child: DashedBorder(
              color: AppColors.borderStrong,
              radius: 16,
              strokeWidth: 1.5,
              fill: AppColors.surfaceVariant,
              child: SizedBox(
                height: 140,
                width: double.infinity,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const AppIcon(
                      AppIcons.upload,
                      size: 28,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap to upload images',
                      style: AppText.body(
                        size: 14,
                        weight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'or drag and drop',
                      style: AppText.body(
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add clear, high-quality images of your work',
                      style: AppText.body(
                        size: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Spread across the width; on narrow phones the 64 px slots shrink a
        // little instead of running off the edge.
        LayoutBuilder(
          builder: (context, box) {
            final slots = [
              for (var i = 0; i < maxServiceImages; i++)
                i < images.length
                    ? _FilledSlot(
                        media: images[i],
                        isCover: i == 0,
                        onRemove: () => onRemove(i),
                      )
                    : _EmptySlot(onTap: onAdd),
            ];
            const gap = 8.0;
            if (box.maxWidth >= maxServiceImages * (64 + gap)) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: slots,
              );
            }
            return FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  for (final (i, slot) in slots.indexed) ...[
                    if (i > 0) const SizedBox(width: gap),
                    slot,
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add image',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.borderStrong),
          ),
          child: Stack(
            children: [
              const Center(
                child: AppIcon(
                  AppIcons.image,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
              Positioned(
                right: 3,
                bottom: 3,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppColors.textSecondary,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: const Center(
                    child: AppIcon(
                      AppIcons.plus,
                      size: 10,
                      color: AppColors.surface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilledSlot extends StatelessWidget {
  const _FilledSlot({
    required this.media,
    required this.isCover,
    required this.onRemove,
  });

  final DraftMedia media;
  final bool isCover;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: DraftMediaImage(media),
          ),
          if (isCover)
            Positioned(
              left: 3,
              bottom: 3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Cover',
                  style: AppText.body(size: 10, color: AppColors.onPrimary),
                ),
              ),
            ),
          Positioned(
            top: 2,
            right: 2,
            child: Semantics(
              button: true,
              label: 'Remove image',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: AppIcon(
                      AppIcons.x,
                      size: 12,
                      color: AppColors.textPrimary,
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

class _PublishCard extends StatelessWidget {
  const _PublishCard({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: AppIcon(AppIcons.bell, size: 18, color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Publish New Arrival',
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value
                      ? 'Make this new arrival visible to clients immediately.'
                      : 'Saved as a draft. Clients will not see it yet.',
                  style: AppText.body(size: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SettingsSwitch(
            value: value,
            onChanged: onChanged,
            label: 'Publish New Arrival',
          ),
        ],
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({
    required this.label,
    required this.busy,
    required this.onTap,
  });

  final String label;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AppColors.primary,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onTap,
          child: SizedBox(
            height: 54,
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.surface,
                      ),
                    )
                  : Text(
                      label,
                      style: AppText.body(
                        size: 16,
                        weight: FontWeight.w700,
                        color: AppColors.surface,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
