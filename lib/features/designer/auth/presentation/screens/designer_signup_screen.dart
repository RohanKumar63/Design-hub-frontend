import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/auth_config.dart';
import '../../../../../core/config/designer_config.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_logo.dart';
import '../../../../../core/widgets/fit_scroll.dart';
import '../../../../../core/widgets/option_picker.dart';
import '../../../../auth/domain/auth_repository.dart';
import '../../../../auth/presentation/widgets/auth_form_widgets.dart';
import '../../../catalog/domain/designer_catalog_repository.dart';
import '../../../common/presentation/widgets/designer_field.dart';
import '../../../store_location/presentation/widgets/use_current_location_button.dart';
import '../../../store_location/domain/store_location.dart';
import '../../../store_location/presentation/widgets/pin_fields.dart';
import '../../data/signup_details_store.dart';
import '../../domain/designer_auth_repository.dart';

/// DESIGNER section: sign up (Figma 55:1241).
class DesignerSignupScreen extends StatefulWidget {
  const DesignerSignupScreen({super.key, this.authRepository, this.catalog});

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerAuthRepository? authRepository;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerCatalogRepository? catalog;

  @override
  State<DesignerSignupScreen> createState() => _DesignerSignupScreenState();
}

class _DesignerSignupScreenState extends State<DesignerSignupScreen> {
  DesignerAuthRepository get _authRepository =>
      widget.authRepository ?? Services.instance.designerAuth;
  DesignerCatalogRepository get _catalog =>
      widget.catalog ?? Services.instance.designerCatalog;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// The server takes Gmail addresses only for designers.
  static bool _isGmail(String email) =>
      email.trim().toLowerCase().endsWith('@gmail.com');

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _brand = TextEditingController();
  final _category = TextEditingController();
  final _gst = TextEditingController();
  final _address = TextEditingController();
  final _location = TextEditingController();

  /// The place "Use my current location" found: its pin goes with the
  /// sign-up and to store setup.
  StoreLocation? _detected;

  /// Latitude / longitude shown under Location and sent with the sign-up:
  /// from GPS, else looked up from the typed place.
  ({double latitude, double longitude})? _coords;
  bool _findingCoords = false;
  Timer? _lookup;
  int _lookupRun = 0;

  /// Typed Location: clears the old pin and looks the place up once the
  /// designer stops typing (no lookup per key press).
  void _onLocationTyped(String text) {
    _clearError('location');
    if (_pin != null) return; // Still the GPS place.
    _lookup?.cancel();
    setState(() => _coords = null);
    if (text.trim().length < 3) return;
    _lookup = Timer(const Duration(milliseconds: 900), () => _lookUp(text));
  }

  Future<void> _lookUp(String text) async {
    final run = ++_lookupRun;
    setState(() => _findingCoords = true);
    ({double latitude, double longitude})? found;
    try {
      found = await Services.instance.storeLocation.coordinatesOf(text);
    } catch (_) {
      // Not found: the fields stay empty.
    }
    if (!mounted || run != _lookupRun) return;
    setState(() {
      _coords = found;
      _findingCoords = false;
    });
  }

  /// The pin only while the Location field still shows the found place
  /// (typed over by hand = no pin).
  StoreLocation? get _pin =>
      _detected != null &&
          _detected!.hasPin &&
          _detected!.placeName.isNotEmpty &&
          _location.text.trim() == _detected!.placeName
      ? _detected
      : null;

  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _agreed = false;
  bool _busy = false;
  final Map<String, String> _errors = {};
  String? _formError;

  @override
  void dispose() {
    for (final c in [
      _name,
      _email,
      _mobile,
      _password,
      _confirm,
      _brand,
      _category,
      _gst,
      _address,
      _location,
    ]) {
      c.dispose();
    }
    _lookup?.cancel();
    super.dispose();
  }

  void _clearError(String key) {
    if (_errors.containsKey(key)) setState(() => _errors.remove(key));
  }

  bool _validate() {
    final errors = <String, String>{};
    if (_name.text.trim().isEmpty) errors['name'] = 'Enter your full name';
    if (!_emailPattern.hasMatch(_email.text.trim())) {
      errors['email'] = 'Enter a valid email address';
    } else if (!_isGmail(_email.text)) {
      errors['email'] = 'Use a Gmail address (name@gmail.com)';
    }
    if (_mobile.text.isEmpty) {
      errors['mobile'] = 'Enter your mobile number';
    } else if (!DesignerConfig.mobilePattern.hasMatch(_mobile.text)) {
      errors['mobile'] = 'Enter a valid 10-digit mobile number';
    }
    if (_password.text.length < AuthConfig.minPasswordLength) {
      errors['password'] =
          'Use at least ${AuthConfig.minPasswordLength} characters';
    }
    if (_confirm.text != _password.text) {
      errors['confirm'] = 'Passwords do not match';
    }
    if (_brand.text.trim().isEmpty) {
      errors['brand'] = 'Enter your brand or studio name';
    }
    if (_category.text.isEmpty) errors['category'] = 'Select a category';
    // TODO(confirm): GST is shown without "(Optional)" in Figma, so it is required.
    if (!DesignerConfig.gstPattern.hasMatch(_gst.text.trim().toUpperCase())) {
      errors['gst'] = 'Enter a valid 15-character GST number';
    }
    if (_address.text.trim().isEmpty) errors['address'] = 'Enter your address';
    if (_location.text.trim().isEmpty) {
      errors['location'] = 'Tap "Use my current location" or type your area';
    }
    setState(() {
      _errors
        ..clear()
        ..addAll(errors);
      _formError = _agreed
          ? null
          : 'Please accept the Terms & Conditions and Privacy Policy';
    });
    return errors.isEmpty && _agreed;
  }

  Future<void> _submit() async {
    if (!_validate()) return;
    setState(() => _busy = true);
    try {
      // The server stores the pin with the sign-up: from GPS, else from
      // the typed place name (the phone's geocoder).
      _lookup?.cancel();
      var pin = _coords;
      if (pin == null) {
        try {
          pin = await Services.instance.storeLocation.coordinatesOf(
            _location.text,
          );
        } catch (_) {
          // Sent without a pin.
        }
      }
      final challenge = await _authRepository.register(
        DesignerRegistration(
          fullName: _name.text.trim(),
          email: _email.text.trim(),
          mobile: _mobile.text,
          password: _password.text,
          brandName: _brand.text.trim(),
          category: _category.text,
          gstNumber: _gst.text.trim().toUpperCase(),
          address: _address.text.trim(),
          location: _location.text.trim(),
          latitude: pin?.latitude,
          longitude: pin?.longitude,
        ),
      );
      // Store setup (after approval) starts from these on this phone.
      await SignupDetailsStore.save(
        _email.text,
        SignupDetails(
          brandName: _brand.text.trim(),
          category: _category.text,
          mobile: _mobile.text,
          address: _address.text.trim(),
          location: _pin,
        ),
      );
      if (!mounted) return;
      // Backend: confirm the email first (same code screen as customers).
      if (challenge != null) {
        context.go(AppRoutes.signupVerify, extra: challenge);
      } else {
        context.go(AppRoutes.designerVerification);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _formError = e.message);
    } catch (_) {
      // A broken answer or a bug: never a silent spinner.
      if (mounted) {
        setState(() => _formError = 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickCategory() async {
    try {
      final options = await _catalog.loadCategories();
      if (!mounted) return;
      final picked = await showOptionPicker(
        context,
        title: 'Select your design category',
        options: options,
        selected: _category.text.isEmpty ? null : _category.text,
      );
      if (picked != null) {
        setState(() {
          _category.text = picked;
          _errors.remove('category');
        });
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load categories. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = DesignerFieldStyle.signup;
    final linkStyle = AppText.body(
      size: 11,
      weight: FontWeight.w600,
      color: AppColors.secondary,
    ).copyWith(decoration: TextDecoration.underline);
    final bodyStyle = AppText.body(
      size: 11,
      color: AppColors.primaryDark,
      height: 1.4,
    );

    return Scaffold(
      backgroundColor: AppColors.authBackground,
      body: SafeArea(
        child: FitScroll(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () => context.go(AppRoutes.designerLogin),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppIcon(
                        AppIcons.arrowLeft,
                        size: 16,
                        color: AppColors.primaryDark,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Back',
                        style: AppText.body(
                          size: 13,
                          weight: FontWeight.w600,
                          color: AppColors.primaryDark,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 9),
              Center(child: AppLogo.medium()),
              const SizedBox(height: 15),
              Center(
                child: Text(
                  'Designer Sign Up',
                  textAlign: TextAlign.center,
                  style: AppText.heading(
                    size: 32,
                    weight: FontWeight.w700,
                    color: AppColors.primaryDark,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  'Join our creative community and showcase your talent.',
                  textAlign: TextAlign.center,
                  style: AppText.body(
                    size: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 15),
              DesignerField(
                label: 'Full Name',
                hint: 'Enter your full name',
                iconAsset: AppIcons.user,
                controller: _name,
                style: style,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                errorText: _errors['name'],
                onChanged: (_) => _clearError('name'),
              ),
              const SizedBox(height: 12),
              DesignerField(
                label: 'Email Address',
                hint: 'you@example.com',
                iconAsset: AppIcons.mail,
                controller: _email,
                style: style,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                errorText: _errors['email'],
                onChanged: (_) => _clearError('email'),
              ),
              const SizedBox(height: 12),
              DesignerField(
                label: 'Mobile Number',
                hint: '10-digit mobile number',
                leadingText: '+91',
                controller: _mobile,
                style: style,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 10,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.telephoneNumberNational],
                errorText: _errors['mobile'],
                onChanged: (_) => _clearError('mobile'),
              ),
              const SizedBox(height: 12),
              DesignerField(
                label: 'Password',
                hint: 'Create a strong password',
                iconAsset: AppIcons.lock,
                controller: _password,
                style: style,
                obscure: _hidePassword,
                onToggleObscure: () =>
                    setState(() => _hidePassword = !_hidePassword),
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                errorText: _errors['password'],
                onChanged: (_) => _clearError('password'),
              ),
              const SizedBox(height: 12),
              DesignerField(
                label: 'Confirm Password',
                hint: 'Confirm your password',
                iconAsset: AppIcons.lock,
                controller: _confirm,
                style: style,
                obscure: _hideConfirm,
                onToggleObscure: () =>
                    setState(() => _hideConfirm = !_hideConfirm),
                textInputAction: TextInputAction.next,
                errorText: _errors['confirm'],
                onChanged: (_) => _clearError('confirm'),
              ),
              const SizedBox(height: 12),
              DesignerField(
                label: 'Business/Brand Name',
                hint: 'Enter your brand or studio name',
                iconAsset: AppIcons.briefcase,
                controller: _brand,
                style: style,
                textInputAction: TextInputAction.next,
                errorText: _errors['brand'],
                onChanged: (_) => _clearError('brand'),
              ),
              const SizedBox(height: 12),
              DesignerField(
                label: 'Category',
                hint: 'Select your design category',
                iconAsset: AppIcons.layoutGrid,
                controller: _category,
                style: style,
                onTap: _pickCategory,
                errorText: _errors['category'],
              ),
              const SizedBox(height: 12),
              DesignerField(
                label: 'GST Number',
                hint: 'Enter GST Number',
                iconAsset: AppIcons.layoutGrid,
                controller: _gst,
                style: style,
                maxLength: 15,
                textInputAction: TextInputAction.next,
                errorText: _errors['gst'],
                onChanged: (_) => _clearError('gst'),
              ),
              const SizedBox(height: 12),
              DesignerField(
                label: 'Address',
                hint: 'Enter Your Address',
                iconAsset: AppIcons.layoutGrid,
                controller: _address,
                style: style,
                textInputAction: TextInputAction.next,
                errorText: _errors['address'],
                onChanged: (_) => _clearError('address'),
              ),
              const SizedBox(height: 12),
              // The place name from GPS ("Area, City, State Pincode,
              // Country"); typing it is allowed when GPS is unavailable.
              DesignerField(
                label: 'Location',
                hint: 'Area, city, state',
                iconAsset: AppIcons.mapPin,
                controller: _location,
                style: style,
                textInputAction: TextInputAction.done,
                errorText: _errors['location'],
                onChanged: _onLocationTyped,
                onSubmitted: (_) => _submit(),
              ),
              UseCurrentLocationButton(
                onFound: (found) {
                  final place = found.placeName.isNotEmpty
                      ? found.placeName
                      : UseCurrentLocationButton.addressOf(found);
                  _lookup?.cancel();
                  _lookupRun++;
                  setState(() {
                    if (place.isNotEmpty) _location.text = place;
                    _detected = found.copyWith(placeName: place);
                    _coords = found.hasPin
                        ? (
                            latitude: found.latitude!,
                            longitude: found.longitude!,
                          )
                        : null;
                    _findingCoords = false;
                    _errors.remove('location');
                  });
                },
              ),
              const SizedBox(height: 4),
              PinFields(
                latitude: _coords?.latitude,
                longitude: _coords?.longitude,
                finding: _findingCoords,
                style: style,
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  AppCheckbox(
                    value: _agreed,
                    semanticLabel: 'Accept the Terms & Conditions',
                    tickSize: 12,
                    onChanged: (v) => setState(() {
                      _agreed = v;
                      _formError = null;
                    }),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: 'I agree to the ',
                        style: bodyStyle,
                        children: [
                          WidgetSpan(
                            alignment: PlaceholderAlignment.baseline,
                            baseline: TextBaseline.alphabetic,
                            child: GestureDetector(
                              onTap: () =>
                                  context.push(AppRoutes.designerTerms),
                              child: Text(
                                'Terms & Conditions',
                                style: linkStyle,
                              ),
                            ),
                          ),
                          TextSpan(text: ' and ', style: bodyStyle),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.baseline,
                            baseline: TextBaseline.alphabetic,
                            child: GestureDetector(
                              onTap: () =>
                                  context.push(AppRoutes.designerPrivacy),
                              child: Text('Privacy Policy', style: linkStyle),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (_formError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    _formError!,
                    style: AppText.body(size: 12, color: AppColors.error),
                  ),
                ),
              const SizedBox(height: 15),
              AppButton(
                label: 'Sign Up as Designer',
                iconAsset: AppIcons.arrowRight,
                height: 45,
                radius: 24,
                background: AppColors.primary,
                loading: _busy,
                labelStyle: AppText.body(
                  size: 14,
                  weight: FontWeight.w700,
                  color: AppColors.surface,
                ),
                onPressed: _submit,
              ),
              const SizedBox(height: 15),
              Center(
                child: GestureDetector(
                  onTap: () => context.go(AppRoutes.designerLogin),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text.rich(
                      TextSpan(
                        text: 'Already have a designer account? ',
                        style: AppText.body(
                          size: 12,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                        children: [
                          TextSpan(
                            text: 'Log In',
                            style: AppText.body(
                              size: 12,
                              weight: FontWeight.w700,
                              color: AppColors.secondary,
                              height: 1.4,
                            ).copyWith(decoration: TextDecoration.underline),
                          ),
                        ],
                      ),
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
