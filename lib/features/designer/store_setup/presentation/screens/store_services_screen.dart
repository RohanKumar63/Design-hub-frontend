import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/designer_config.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/media/media_picker.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/dashed_border.dart';
import '../../../../../core/widgets/fit_scroll.dart';
import '../../../../../core/widgets/option_picker.dart';
import '../../../catalog/domain/designer_catalog_repository.dart';
import '../../../common/presentation/widgets/designer_field.dart';
import '../../../services/domain/designer_service.dart'
    show
        maxDeliveryDays,
        maxServiceDescription,
        maxServiceTitle,
        maxStoreServices,
        minServicePrice,
        serviceLimitMessage;
import '../../data/store_setup_draft_store.dart';
import '../../domain/store_setup_models.dart';
import '../widgets/store_setup_widgets.dart';

/// Form state for one collection block. Same fields and limits as Add /
/// Edit Collection.
class _ServiceForm {
  _ServiceForm(String category)
    : category = TextEditingController(text: category);

  /// Puts back a block typed earlier.
  _ServiceForm.from(ServiceFormValues v)
    : category = TextEditingController(text: v.category) {
    title.text = v.title;
    description.text = v.description;
    price.text = v.price;
    priceMax.text = v.priceMax;
    delivery.text = v.delivery;
    images.addAll(v.images);
  }

  final title = TextEditingController();
  final TextEditingController category;
  final description = TextEditingController();
  final price = TextEditingController();
  final priceMax = TextEditingController();
  final delivery = TextEditingController();
  final List<PickedImage> images = [];
  final Map<String, String> errors = {};

  List<TextEditingController> get fields => [
    title,
    category,
    description,
    price,
    priceMax,
    delivery,
  ];

  ServiceFormValues get values => ServiceFormValues(
    title: title.text,
    category: category.text,
    description: description.text,
    price: price.text,
    priceMax: priceMax.text,
    delivery: delivery.text,
    images: List.of(images),
  );

  void dispose() {
    title.dispose();
    category.dispose();
    description.dispose();
    price.dispose();
    priceMax.dispose();
    delivery.dispose();
  }

  void clear(String defaultCategory) {
    title.clear();
    category.text = defaultCategory;
    description.clear();
    price.clear();
    priceMax.clear();
    delivery.clear();
    images.clear();
    errors.clear();
  }
}

/// DESIGNER section: store setup, step 2 "Services" (Figma 55:1824).
class StoreServicesScreen extends StatefulWidget {
  const StoreServicesScreen({
    super.key,
    this.draft = const StoreSetupDraft(),
    this.catalog,
    this.picker = const GalleryMediaPicker(),
  });

  /// What was entered on the previous step.
  final StoreSetupDraft draft;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerCatalogRepository? catalog;
  final MediaPicker picker;

  @override
  State<StoreServicesScreen> createState() => _StoreServicesScreenState();
}

class _StoreServicesScreenState extends State<StoreServicesScreen> {
  DesignerCatalogRepository get _catalog =>
      widget.catalog ?? Services.instance.designerCatalog;

  /// New collections start in the store's category from step 1.
  String get _storeCategory => widget.draft.basicInfo?.category ?? '';

  /// What was typed before (Previous then Next, or the app was closed),
  /// else one empty block.
  late final List<_ServiceForm> _forms = StoreSetupDraftStore.services.isEmpty
      ? [_ServiceForm(_storeCategory)]
      : [for (final v in StoreSetupDraftStore.services) _ServiceForm.from(v)];

  @override
  void initState() {
    super.initState();
    _forms.forEach(_listen);
  }

  void _listen(_ServiceForm form) {
    for (final c in form.fields) {
      c.addListener(_remember);
    }
  }

  void _remember() {
    StoreSetupDraftStore.services = [for (final f in _forms) f.values];
    StoreSetupDraftStore.changed();
  }

  @override
  void dispose() {
    for (final f in _forms) {
      f.dispose();
    }
    super.dispose();
  }

  void _snack(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  void _addService() {
    if (_forms.length >= maxStoreServices) {
      return _snack(serviceLimitMessage);
    }
    final form = _ServiceForm(_storeCategory);
    _listen(form);
    setState(() => _forms.add(form));
    _remember();
  }

  void _removeService(_ServiceForm form) {
    setState(() {
      if (_forms.length == 1) {
        form.clear(_storeCategory);
      } else {
        _forms.remove(form);
        form.dispose();
      }
    });
    _remember();
  }

  Future<void> _pickCategory(_ServiceForm form) async {
    try {
      final options = await _catalog.loadCategories();
      if (!mounted) return;
      final picked = await showOptionPicker(
        context,
        title: 'Category',
        options: options,
        selected: form.category.text.isEmpty ? null : form.category.text,
      );
      if (picked != null) {
        setState(() {
          form.category.text = picked;
          form.errors.remove('category');
        });
      }
    } catch (_) {
      if (mounted) _snack('Could not load options. Try again.');
    }
  }

  Future<void> _chooseImages(_ServiceForm form) async {
    final room = DesignerConfig.maxServiceImages - form.images.length;
    if (room <= 0) {
      _snack('You can add up to ${DesignerConfig.maxServiceImages} images.');
      return;
    }
    try {
      final picked = await widget.picker.pickImages(limit: room);
      if (!mounted || picked.isEmpty) return;
      final accepted = <PickedImage>[];
      var tooBig = 0;
      for (final image in picked) {
        if (image.sizeInBytes > DesignerConfig.maxImageBytes) {
          tooBig++;
        } else if (accepted.length < room) {
          accepted.add(image);
        }
      }
      setState(() => form.images.addAll(accepted));
      _remember();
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

  bool _validate() {
    var valid = true;
    for (final f in _forms) {
      f.errors.clear();
      if (f.title.text.trim().isEmpty) {
        f.errors['title'] = 'Enter a new arrival title';
      }
      if (f.category.text.isEmpty) f.errors['category'] = 'Choose a category';
      if (f.description.text.trim().isEmpty) {
        f.errors['description'] = 'Describe your new arrival';
      }
      final price = int.tryParse(f.price.text.trim());
      if (price == null || price <= 0) {
        f.errors['price'] = 'Enter the starting price';
      } else if (price < minServicePrice) {
        f.errors['price'] =
            'Price must be at least ${Formatters.rupees(minServicePrice)}';
      }
      final priceMax = int.tryParse(f.priceMax.text.trim());
      if (priceMax == null || priceMax <= 0) {
        f.errors['priceMax'] = 'Enter the highest price';
      } else if (price != null && priceMax < price) {
        f.errors['priceMax'] = 'Must be at least the starting price';
      }
      final days = int.tryParse(f.delivery.text.trim());
      if (days == null || days <= 0) {
        f.errors['delivery'] = 'Enter the delivery time in days';
      } else if (days > maxDeliveryDays) {
        f.errors['delivery'] = 'Delivery can be at most $maxDeliveryDays days';
      }
      if (f.errors.isNotEmpty) valid = false;
    }
    setState(() {});
    return valid;
  }

  void _next() {
    if (!_validate()) return;
    final services = [
      for (final f in _forms)
        ServiceDraft(
          title: f.title.text.trim(),
          category: f.category.text,
          description: f.description.text.trim(),
          priceInr: int.parse(f.price.text.trim()),
          priceMaxInr: int.parse(f.priceMax.text.trim()),
          deliveryDays: int.parse(f.delivery.text.trim()),
          images: List.of(f.images),
        ),
    ];
    context.push(
      AppRoutes.storePortfolio,
      extra: widget.draft.copyWith(services: services),
    );
  }

  @override
  Widget build(BuildContext context) {
    const look = StoreSetupLook.services;
    return Scaffold(
      backgroundColor: look.background,
      body: SafeArea(
        child: FitScroll(
          padding: const EdgeInsets.only(bottom: 32),
          child: Column(
            children: [
              StoreSetupHeader(
                look: look,
                subtitle: 'Add the new arrivals you offer to let clients know how you can help.',
                currentStep: 1,
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.storeBasicInfo),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.shadow,
                        blurRadius: 6,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CardHeader(onAdd: _addService),
                      for (final form in _forms) ...[
                        const SizedBox(height: 20),
                        _ServiceBlock(
                          form: form,
                          onChanged: () => setState(() {}),
                          onPickCategory: () => _pickCategory(form),
                          onChooseImages: () => _chooseImages(form),
                          onRemoveImage: (i) {
                            setState(() => form.images.removeAt(i));
                            _remember();
                          },
                          onRemove: () => _removeService(form),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: StoreSetupFooterButton(
                        label: 'Previous',
                        leadingIcon: AppIcons.arrowLeft,
                        outlined: true,
                        onTap: () => context.canPop()
                            ? context.pop()
                            : context.go(AppRoutes.storeBasicInfo),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: StoreSetupFooterButton(
                        label: 'Next: Add Collection',
                        trailingIcon: AppIcons.arrowRight,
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
  const _CardHeader({required this.onAdd});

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
                'Add New Arrivals',
                style: AppText.heading(
                  size: 20,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'List the new arrivals you offer.',
                style: AppText.body(
                  size: 13,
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
                    'Add New Arrival',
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

class _ServiceBlock extends StatelessWidget {
  const _ServiceBlock({
    required this.form,
    required this.onChanged,
    required this.onPickCategory,
    required this.onChooseImages,
    required this.onRemoveImage,
    required this.onRemove,
  });

  final _ServiceForm form;
  final VoidCallback onChanged;
  final VoidCallback onPickCategory;
  final VoidCallback onChooseImages;
  final ValueChanged<int> onRemoveImage;
  final VoidCallback onRemove;

  void _clear(String key) {
    if (form.errors.remove(key) != null) onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final style = DesignerFieldStyle.services;
    return Column(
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
                label: 'New Arrival Title',
                isRequired: true,
                hint: 'E.g. Bridal Lehenga Design',
                iconAsset: AppIcons.layoutGrid,
                controller: form.title,
                style: style,
                maxLength: maxServiceTitle,
                textInputAction: TextInputAction.next,
                errorText: form.errors['title'],
                onChanged: (_) => _clear('title'),
              ),
              const SizedBox(height: 16),
              DesignerField(
                label: 'Category',
                isRequired: true,
                hint: 'Select Category',
                iconAsset: AppIcons.layoutGrid,
                controller: form.category,
                style: style,
                showChevron: true,
                errorText: form.errors['category'],
                onTap: onPickCategory,
              ),
              const SizedBox(height: 16),
              _DescriptionField(
                controller: form.description,
                errorText: form.errors['description'],
                onChanged: () {
                  form.errors.remove('description');
                  onChanged();
                },
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: DesignerField(
                      label: 'Price From (INR)',
                      isRequired: true,
                      hint: 'e.g. 15000',
                      leadingText: '₹',
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      maxLength: 7,
                      controller: form.price,
                      style: style,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      errorText: form.errors['price'],
                      onChanged: (_) => _clear('price'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DesignerField(
                      label: 'Price Up To (INR)',
                      isRequired: true,
                      hint: 'e.g. 25000',
                      leadingText: '₹',
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      maxLength: 7,
                      controller: form.priceMax,
                      style: style,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      errorText: form.errors['priceMax'],
                      onChanged: (_) => _clear('priceMax'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: DesignerField(
                      label: 'Delivery Time',
                      isRequired: true,
                      hint: 'e.g. 7',
                      iconAsset: AppIcons.clock,
                      trailingText: 'Days',
                      controller: form.delivery,
                      style: style,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      maxLength: 3,
                      errorText: form.errors['delivery'],
                      onChanged: (_) => _clear('delivery'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Spacer(),
                ],
              ),
              const SizedBox(height: 16),
              Text('New Arrival Images (Optional)', style: style.labelStyle),
              const SizedBox(height: 6),
              _UploadBox(onChoose: onChooseImages),
              if (form.images.isNotEmpty) ...[
                const SizedBox(height: 10),
                _Thumbnails(images: form.images, onRemove: onRemoveImage),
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
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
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
                      'Remove New Arrival',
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

class _DescriptionField extends StatelessWidget {
  const _DescriptionField({
    required this.controller,
    required this.onChanged,
    this.errorText,
  });

  final TextEditingController controller;
  final VoidCallback onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final style = DesignerFieldStyle.services;
    final hasError = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel('Description', style: style.labelStyle, isRequired: true),
        const SizedBox(height: 6),
        Container(
          height: 100,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: hasError ? AppColors.error : AppColors.border,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppIcon(
                      AppIcons.fileText,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        maxLength: maxServiceDescription,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(
                            maxServiceDescription,
                          ),
                        ],
                        onChanged: (_) => onChanged(),
                        style: style.textStyle.copyWith(height: 1.4),
                        decoration: InputDecoration(
                          isDense: true,
                          counterText: '',
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          hintText: "Describe your collection, what's included, duration, etc.",
                          hintStyle: style.hintStyle.copyWith(height: 1.4),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, _) => Text(
                    '${value.text.length}/$maxServiceDescription',
                    style: AppText.body(
                      size: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 6),
            child: Text(
              errorText!,
              style: AppText.body(size: 11.5, color: AppColors.error),
            ),
          ),
      ],
    );
  }
}

class _UploadBox extends StatelessWidget {
  const _UploadBox({required this.onChoose});

  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final maxMb = DesignerConfig.maxImageBytes ~/ (1024 * 1024);
    return DashedBorder(
      color: AppColors.textDisabled,
      fill: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const AppIcon(
              AppIcons.image,
              size: 24,
              color: AppColors.textPrimary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Upload up to ${DesignerConfig.maxServiceImages} images',
                    style: AppText.body(
                      size: 11,
                      weight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'JPG, PNG (Max ${maxMb}MB each)',
                    style: AppText.body(
                      size: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Material(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(6),
              child: InkWell(
                onTap: onChoose,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Text(
                    'Choose Files',
                    style: AppText.body(
                      size: 12,
                      weight: FontWeight.w600,
                      color: AppColors.textPrimary,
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

class _Thumbnails extends StatelessWidget {
  const _Thumbnails({required this.images, required this.onRemove});

  final List<PickedImage> images;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) => Stack(
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                images[i].bytes,
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: AppColors.primaryLight,
                  child: SizedBox(width: 64, height: 64),
                ),
              ),
            ),
            Positioned(
              top: -6,
              right: -6,
              child: Semantics(
                button: true,
                label: 'Remove image',
                child: GestureDetector(
                  onTap: () => onRemove(i),
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: const BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: AppIcon(
                        AppIcons.x,
                        size: 12,
                        color: AppColors.onPrimary,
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
