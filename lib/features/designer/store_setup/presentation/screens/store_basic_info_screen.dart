import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/config/designer_config.dart';
import '../../../../../core/moderation/content_filter.dart';
import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/fit_scroll.dart';
import '../../../../../core/widgets/option_picker.dart';
import '../../../../../core/session/session.dart';
import '../../../auth/data/signup_details_store.dart';
import '../../../catalog/domain/designer_catalog_repository.dart';
import '../../../store_location/presentation/widgets/pin_fields.dart';
import '../../../store_location/presentation/widgets/use_current_location_button.dart';
import '../../../common/presentation/widgets/designer_field.dart';
import '../../data/store_setup_draft_store.dart';
import '../../domain/store_setup_models.dart';
import '../widgets/store_setup_widgets.dart';

/// DESIGNER section: store setup, step 1 "Basic Info" (Figma 55:1696).
class StoreBasicInfoScreen extends StatefulWidget {
  const StoreBasicInfoScreen({super.key, this.catalog});

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerCatalogRepository? catalog;

  @override
  State<StoreBasicInfoScreen> createState() => _StoreBasicInfoScreenState();
}

class _StoreBasicInfoScreenState extends State<StoreBasicInfoScreen> {
  DesignerCatalogRepository get _catalog =>
      widget.catalog ?? Services.instance.designerCatalog;

  final _brand = TextEditingController();
  final _tagline = TextEditingController();
  final _category = TextEditingController();
  final _experience = TextEditingController();
  final _address = TextEditingController();
  final _mobile = TextEditingController();
  final Map<String, String> _errors = {};

  List<TextEditingController> get _fields => [
    _brand,
    _tagline,
    _category,
    _experience,
    _address,
    _mobile,
  ];

  @override
  void initState() {
    super.initState();
    _fill();
    // After an app restart the saved draft comes from the phone.
    StoreSetupDraftStore.restore().then((_) {
      if (mounted && _fields.every((c) => c.text.isEmpty)) _fill();
      // A new store: start from what was given at sign-up.
      if (mounted && _fields.every((c) => c.text.isEmpty)) _prefill();
    });
    for (final c in _fields) {
      c.addListener(_remember);
    }
  }

  /// Puts back what was typed before (Previous, or the app was closed).
  void _fill() {
    final info = StoreSetupDraftStore.basicInfo;
    if (info == null) return;
    _brand.text = info.brandName;
    _tagline.text = info.tagline;
    _category.text = info.category;
    _experience.text = info.experience;
    _address.text = info.studioAddress;
    _mobile.text = info.mobile;
  }

  /// Fills the empty fields from the sign-up: the server's copy first
  /// (`GET /api/designer/setup/basic-info`), then what this phone kept
  /// ([SignupDetailsStore]: mobile, address and the location pin, which
  /// the server does not keep yet). Never overwrites what was typed.
  Future<void> _prefill() async {
    StoreBasicInfo? server;
    try {
      server = await Services.instance.storeSetup.loadSignupDetails();
    } catch (_) {
      // Start empty.
    }
    final local = await SignupDetailsStore.load(Session.user?.email ?? '');
    if (!mounted) return;
    void put(TextEditingController c, List<String?> values) {
      if (c.text.isNotEmpty) return;
      final v = values.firstWhere(
        (v) => v != null && v.trim().isNotEmpty,
        orElse: () => null,
      );
      if (v != null) c.text = v.trim();
    }

    setState(() {
      put(_brand, [server?.brandName, local?.brandName]);
      put(_category, [server?.category, local?.category]);
      put(_tagline, [server?.tagline]);
      put(_mobile, [server?.mobile, local?.mobile]);
      put(_address, [server?.studioAddress, local?.address]);
    });
    if (local?.location case final pin? when pin.hasPin) {
      setState(() => StoreSetupDraftStore.location ??= pin);
    }
  }

  StoreBasicInfo get _info => StoreBasicInfo(
    brandName: _brand.text.trim(),
    tagline: _tagline.text.trim(),
    category: _category.text,
    experience: _experience.text,
    mobile: _mobile.text,
    studioAddress: _address.text.trim(),
  );

  void _remember() {
    StoreSetupDraftStore.basicInfo = _info;
    StoreSetupDraftStore.changed();
  }

  @override
  void dispose() {
    for (final c in [
      _brand,
      _tagline,
      _category,
      _experience,
      _address,
      _mobile,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _clearError(String key) {
    if (_errors.containsKey(key)) setState(() => _errors.remove(key));
  }

  Future<void> _pick({
    required String key,
    required String title,
    required TextEditingController controller,
    required Future<List<String>> Function() load,
  }) async {
    try {
      final options = await load();
      if (!mounted) return;
      final picked = await showOptionPicker(
        context,
        title: title,
        options: options,
        selected: controller.text.isEmpty ? null : controller.text,
      );
      if (picked != null) {
        setState(() {
          controller.text = picked;
          _errors.remove(key);
        });
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load options. Try again.')),
      );
    }
  }

  void _next() {
    final errors = <String, String>{
      if (_brand.text.trim().isEmpty)
        'brand': 'Enter your brand or studio name'
      else
        'brand': ?ContentFilter.validate(_brand.text, fieldName: 'Brand name'),
      'tagline': ?ContentFilter.validate(_tagline.text, fieldName: 'Tagline'),
      if (_category.text.isEmpty) 'category': 'Select your design category',
      if (_experience.text.isEmpty)
        'experience': 'Select your years of experience',
      if (_mobile.text.isEmpty)
        'mobile': 'Enter your mobile number'
      else if (!DesignerConfig.mobilePattern.hasMatch(_mobile.text))
        'mobile': 'Enter a valid 10-digit mobile number',
    };
    setState(() {
      _errors
        ..clear()
        ..addAll(errors);
    });
    if (errors.isNotEmpty) return;
    context.push(
      AppRoutes.storeServices,
      extra: StoreSetupDraft(basicInfo: _info),
    );
  }

  @override
  Widget build(BuildContext context) {
    const look = StoreSetupLook.basic;
    final style = DesignerFieldStyle.storeBasic;
    return Scaffold(
      backgroundColor: look.background,
      body: SafeArea(
        child: FitScroll(
          padding: const EdgeInsets.only(bottom: 40),
          child: Column(
            children: [
              StoreSetupHeader(
                look: look,
                subtitle: 'Create your designer store and start showcasing your talent to the world.',
                currentStep: 0,
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.designerVerification),
              ),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Basic Information',
                      style: AppText.heading(
                        size: 22,
                        weight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tell us about your brand and expertise.',
                      style: AppText.body(
                        size: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    DesignerField(
                      label: 'Business / Brand Name',
                      isRequired: true,
                      hint: 'Enter your brand or studio name',
                      iconAsset: AppIcons.shoppingBag,
                      controller: _brand,
                      style: style,
                      textInputAction: TextInputAction.next,
                      errorText: _errors['brand'],
                      onChanged: (_) => _clearError('brand'),
                    ),
                    const SizedBox(height: 16),
                    DesignerField(
                      label: 'Tagline',
                      isOptional: true,
                      hint: 'E.g. Fashion for a better you',
                      iconAsset: AppIcons.squarePen,
                      controller: _tagline,
                      style: style,
                      textInputAction: TextInputAction.next,
                      errorText: _errors['tagline'],
                      onChanged: (_) => _clearError('tagline'),
                    ),
                    const SizedBox(height: 16),
                    DesignerField(
                      label: 'Category',
                      isRequired: true,
                      hint: 'Select your design category',
                      iconAsset: AppIcons.layoutGrid,
                      controller: _category,
                      style: style,
                      showChevron: true,
                      errorText: _errors['category'],
                      onTap: () => _pick(
                        key: 'category',
                        title: 'Select your design category',
                        controller: _category,
                        load: _catalog.loadCategories,
                      ),
                    ),
                    const SizedBox(height: 16),
                    DesignerField(
                      label: 'Years of Experience',
                      isRequired: true,
                      hint: 'Select years of experience',
                      iconAsset: AppIcons.briefcase,
                      controller: _experience,
                      style: style,
                      showChevron: true,
                      errorText: _errors['experience'],
                      onTap: () => _pick(
                        key: 'experience',
                        title: 'Years of experience',
                        controller: _experience,
                        load: _catalog.loadExperienceRanges,
                      ),
                    ),
                    const SizedBox(height: 16),
                    DesignerField(
                      label: 'Mobile Number',
                      isRequired: true,
                      hint: '10-digit mobile number',
                      leadingText: '+91',
                      controller: _mobile,
                      style: style,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      maxLength: 10,
                      textInputAction: TextInputAction.next,
                      errorText: _errors['mobile'],
                      onChanged: (_) => _clearError('mobile'),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 4),
                      child: Row(
                        children: [
                          const AppIcon(
                            AppIcons.lock,
                            size: 12,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Only our team sees this. '
                              'It is not shown on your store.',
                              style: AppText.body(
                                size: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    DesignerField(
                      label: 'Studio Address',
                      isOptional: true,
                      hint: 'Enter your studio or location',
                      iconAsset: AppIcons.pin,
                      controller: _address,
                      style: style,
                      textInputAction: TextInputAction.done,
                    ),
                    // Fills the address; the city and pin become the store
                    // location when the store is published.
                    UseCurrentLocationButton(
                      onFound: (found) {
                        final address = UseCurrentLocationButton.addressOf(
                          found,
                        );
                        setState(() {
                          StoreSetupDraftStore.location = found;
                          if (address.isNotEmpty) _address.text = address;
                        });
                      },
                    ),
                    const SizedBox(height: 4),
                    // The pin saved as the store location on publish.
                    PinFields(
                      latitude: StoreSetupDraftStore.location?.latitude,
                      longitude: StoreSetupDraftStore.location?.longitude,
                      style: style,
                    ),
                    const SizedBox(height: 20),
                    AppButton(
                      label: 'Next: Add New Arrivals',
                      iconAsset: AppIcons.arrowRight,
                      height: 48,
                      radius: 24,
                      background: AppColors.textPrimary,
                      labelStyle: AppText.body(
                        size: 14,
                        weight: FontWeight.w600,
                        color: AppColors.background,
                      ),
                      onPressed: _next,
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
