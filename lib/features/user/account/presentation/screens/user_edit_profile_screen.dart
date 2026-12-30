import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/network/api_client.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/constants/app_images.dart';
import '../../../../../core/media/media_picker.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/utils/names.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/confirm_dialog.dart';
import '../../../../../core/widgets/option_picker.dart';
import '../../../../../core/widgets/user_avatar.dart';
import '../../domain/user_account.dart';
import '../widgets/account_widgets.dart';
import '../widgets/city_search.dart';

/// USER: Edit Profile (Figma 788:22080), opened from the Profile tab's
/// "Edit profile" / "Complete Profile". Pops `true` when saved, so the
/// Profile tab reloads.
class UserEditProfileScreen extends StatefulWidget {
  const UserEditProfileScreen({
    super.key,
    this.repository,
    this.picker = const GalleryMediaPicker(),
  });

  /// `null` = the app-wide one from [Services] (mock or API).
  final UserAccountRepository? repository;
  final MediaPicker picker;

  @override
  State<UserEditProfileScreen> createState() => _UserEditProfileScreenState();
}

class _UserEditProfileScreenState extends State<UserEditProfileScreen> {
  UserAccountRepository get _repository =>
      widget.repository ?? Services.instance.userAccount;

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  UserDetails? _loaded;
  DateTime? _dob;
  Gender? _gender;
  Set<FashionInterest> _interests = {};
  String _city = '';
  PickedImage? _newAvatar;
  bool _failed = false;

  /// Why loading failed (the server's / network message), if known.
  String? _error;
  bool _busy = false;
  bool _submitted = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _failed = false;
      _error = null;
    });
    try {
      final details = await _repository.loadDetails();
      if (!mounted) return;
      _name.text = details.fullName;
      _email.text = details.email;
      _phone.text = details.phone;
      setState(() {
        _loaded = details;
        _dob = details.dateOfBirth;
        _gender = details.gender;
        _interests = {...details.interests};
        _city = details.city;
        _dirty = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _failed = true;
          _error = switch (e) {
            AccountException(:final message) => message,
            ApiException(:final message) => message,
            _ => null,
          };
        });
      }
    }
  }

  void _change(VoidCallback update) => setState(() {
    update();
    _dirty = true;
  });

  // ---- Validation (shown after the first Save tap) ----

  String? get _nameError => nameProblem(_name.text);

  /// Optional, but if given it must have 10 digits (after +91).
  String? get _phoneError {
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return null;
    final local = digits.length > 10 && digits.startsWith('91')
        ? digits.substring(2)
        : digits;
    return local.length == 10 ? null : 'Enter a 10-digit phone number';
  }

  String? _show(String? e) => _submitted ? e : null;

  // ---- Actions ----

  Future<void> _pickPhoto() async {
    try {
      final picked = await widget.picker.pickImages(limit: 1);
      if (picked.isEmpty || !mounted) return;
      if (picked.first.sizeInBytes > 5 * 1024 * 1024) {
        return accountToast(context, 'Choose a photo under 5 MB');
      }
      _change(() => _newAvatar = picked.first);
    } on MediaPickerException catch (e) {
      if (mounted) accountToast(context, e.message);
    }
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 25),
      firstDate: DateTime(1920),
      // Accounts are for adults and teens: not a future or newborn date.
      lastDate: DateTime(now.year - 13, now.month, now.day),
      helpText: 'Date of birth',
    );
    if (picked != null && mounted) _change(() => _dob = picked);
  }

  Future<void> _pickGender() async {
    final choice = await showOptionPicker(
      context,
      title: 'Gender',
      options: [for (final g in Gender.values) g.label],
      selected: _gender?.label,
    );
    if (choice == null || !mounted) return;
    _change(() => _gender = Gender.values.firstWhere((g) => g.label == choice));
  }

  /// Type to find the city (searched on the server), tap to choose it.
  Future<void> _pickCity() async {
    final choice = await showCitySearchSheet(
      context,
      repository: _repository,
      selected: _city,
    );
    if (choice != null && mounted) _change(() => _city = choice);
  }

  /// Multi-select sheet for the fashion interests. [forSave]: opened
  /// because the server needs one to save; the sheet says so and, once
  /// one is picked, the profile is saved straight away.
  Future<void> _pickInterests({bool forSave = false}) async {
    final picked = await showModalBottomSheet<Set<FashionInterest>>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      // As tall as its content (the default caps it near half the screen).
      isScrollControlled: true,
      builder: (context) =>
          _InterestsSheet(selected: _interests, needOne: forSave),
    );
    if (picked == null || !mounted) return;
    _change(() => _interests = picked);
    if (forSave && picked.isNotEmpty) await _save();
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if ([_nameError, _phoneError].any((e) => e != null)) {
      return accountToast(context, 'Please fix the highlighted fields.');
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await _repository.saveDetails(
        UserDetails(
          fullName: _name.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          dateOfBirth: _dob,
          gender: _gender,
          city: _city,
          avatarUrl: _loaded?.avatarUrl,
          interests: _interests,
        ),
        newAvatar: _newAvatar,
      );
      if (!mounted) return;
      accountToast(context, 'Profile updated');
      context.canPop() ? context.pop(true) : accountBack(context);
    } on AccountException catch (e) {
      if (!mounted) return;
      // Skipped at setup, required by the server: the picker says so
      // itself (no toast over its Done button).
      if (e.message == interestsNeededMessage) {
        setState(() => _busy = false);
        await _pickInterests(forSave: true);
        return;
      }
      accountToast(context, e.message);
    } catch (_) {
      if (mounted) accountToast(context, 'Could not save. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave() async {
    if (_dirty) {
      final discard = await showConfirmDialog(
        context,
        title: 'Discard changes?',
        message: 'Your changes will not be saved.',
        confirmLabel: 'Discard',
        cancelLabel: 'Keep editing',
        destructive: true,
      );
      if (!discard || !mounted) return;
    }
    accountBack(context);
  }

  @override
  Widget build(BuildContext context) {
    final loaded = _loaded;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: AccountPage(
        onBack: _leave,
        art: Positioned(
          top: 0,
          right: 4,
          child: SvgPicture.asset(AppImages.leafEditProfile, height: 186),
        ),
        children: [
          Transform.translate(
            // The title sits on the back button's row, centred.
            offset: const Offset(0, -40),
            child: Column(
              children: [
                Text(
                  'Edit Profile',
                  style: AppText.heading(
                    size: 22,
                    weight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Update your personal information.',
                  style: AppText.body(
                    size: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (loaded == null)
            AccountLoad(failed: _failed, onRetry: _load, message: _error)
          else
            Transform.translate(
              offset: const Offset(0, -28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: _Avatar(
                      url: loaded.avatarUrl,
                      picked: _newAvatar,
                      name: loaded.fullName,
                      onChange: _pickPhoto,
                    ),
                  ),
                  const SizedBox(height: 26),
                  _TextBox(
                    label: 'Full Name',
                    icon: AppIcons.user,
                    controller: _name,
                    error: _show(_nameError),
                    formatters: [
                      LengthLimitingTextInputFormatter(maxNameLength),
                    ],
                    capitalization: TextCapitalization.words,
                    autofill: const [AutofillHints.name],
                    onChanged: () => _change(() {}),
                  ),
                  // The sign-in email is fixed after sign-up (read-only).
                  Semantics(
                    label: 'Email Address, ${_email.text}, cannot be changed',
                    excludeSemantics: true,
                    child: _FieldBox(
                      icon: AppIcons.mail,
                      label: 'Email Address',
                      trailing: AppIcons.lock,
                      child: Text(
                        _email.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 13.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 9),
                    child: Text(
                      "Your email is your sign-in and can't be changed.",
                      style: AppText.body(
                        size: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  _TextBox(
                    label: 'Phone Number',
                    icon: AppIcons.phone,
                    controller: _phone,
                    error: _show(_phoneError),
                    hint: '+91 98765 43210',
                    keyboard: TextInputType.phone,
                    formatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d+ ]')),
                      LengthLimitingTextInputFormatter(16),
                    ],
                    autofill: const [AutofillHints.telephoneNumber],
                    onChanged: () => _change(() {}),
                  ),
                  _PickerBox(
                    label: 'Date of Birth',
                    icon: AppIcons.calendarDays,
                    value: _dob == null ? null : Formatters.dateFull(_dob!),
                    trailing: AppIcons.calendar,
                    onTap: _pickDob,
                  ),
                  _PickerBox(
                    label: 'Gender',
                    icon: AppIcons.users,
                    value: _gender?.label,
                    onTap: _pickGender,
                  ),
                  _PickerBox(
                    label: 'Fashion Interests',
                    icon: AppIcons.heart,
                    value: _interests.isEmpty
                        ? null
                        : [
                            for (final i in FashionInterest.values)
                              if (_interests.contains(i)) i.label,
                          ].join(', '),
                    onTap: _pickInterests,
                  ),
                  _PickerBox(
                    label: 'City',
                    icon: AppIcons.mapPin,
                    value: _city.isEmpty ? null : _city,
                    onTap: _pickCity,
                  ),
                  const InfoNote(
                    'This information will be used to personalize your '
                    'experience and show relevant designers near you.',
                  ),
                  const SizedBox(height: 10),
                  AccountButton(
                    label: 'Save Changes',
                    arrow: true,
                    busy: _busy,
                    onTap: _save,
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: TextButton(
                      onPressed: _busy ? null : _leave,
                      child: Text(
                        'Cancel',
                        style: AppText.body(
                          size: 13,
                          weight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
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

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.url,
    required this.picked,
    required this.name,
    required this.onChange,
  });

  final String? url;

  /// Just chosen, shown before it is saved.
  final PickedImage? picked;
  final String name;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 116,
      height: 110,
      child: Stack(
        children: [
          Positioned(
            left: 3,
            top: 0,
            child: picked != null
                ? ClipOval(
                    child: Image.memory(
                      picked!.bytes,
                      width: 108,
                      height: 108,
                      fit: BoxFit.cover,
                    ),
                  )
                : UserAvatar(
                    url: url,
                    name: name,
                    size: 108,
                    fontSize: 34,
                    iconSize: 36,
                    semanticLabel: name,
                  ),
          ),
          Positioned(
            right: 0,
            bottom: 2,
            child: Semantics(
              button: true,
              label: 'Change profile photo',
              excludeSemantics: true,
              child: Material(
                color: AppColors.primary,
                shape: const CircleBorder(
                  side: BorderSide(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onChange,
                  child: const SizedBox(
                    width: 36,
                    height: 36,
                    child: Center(
                      child: AppIcon(
                        AppIcons.camera,
                        size: 17,
                        color: AppColors.surface,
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

/// Bordered box: icon, small grey label, value under it.
class _FieldBox extends StatelessWidget {
  const _FieldBox({
    required this.icon,
    required this.label,
    required this.child,
    this.error,
    this.trailing,
    this.onTap,
  });

  final String icon;
  final String label;
  final Widget child;
  final String? error;
  final String? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: AppColors.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
              side: BorderSide(
                color: error == null ? AppColors.border : AppColors.error,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 12, 9),
                child: Row(
                  children: [
                    AppIcon(icon, size: 23, color: AppColors.primary),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: AppText.body(
                              size: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          child,
                        ],
                      ),
                    ),
                    if (trailing != null)
                      AppIcon(
                        trailing!,
                        size: 17,
                        color: AppColors.textSecondary,
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 4),
              child: Text(
                error!,
                style: AppText.body(size: 11.5, color: AppColors.error),
              ),
            ),
        ],
      ),
    );
  }
}

class _TextBox extends StatelessWidget {
  const _TextBox({
    required this.label,
    required this.icon,
    required this.controller,
    required this.onChanged,
    this.error,
    this.hint,
    this.keyboard,
    this.formatters,
    this.autofill,
    this.capitalization = TextCapitalization.none,
  });

  final String label;
  final String icon;
  final TextEditingController controller;
  final VoidCallback onChanged;
  final String? error;
  final String? hint;
  final TextInputType? keyboard;
  final List<TextInputFormatter>? formatters;
  final Iterable<String>? autofill;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    return _FieldBox(
      icon: icon,
      label: label,
      error: error,
      child: TextField(
        controller: controller,
        onChanged: (_) => onChanged(),
        keyboardType: keyboard,
        inputFormatters: formatters,
        autofillHints: autofill,
        textCapitalization: capitalization,
        textInputAction: TextInputAction.next,
        style: AppText.body(size: 13.5, color: AppColors.textPrimary),
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          hintText: hint ?? label,
          hintStyle: AppText.body(
            size: 13.5,
            color: AppColors.textHint.withValues(alpha: 0.55),
          ),
          // The box's own label names the field for screen readers.
          semanticCounterText: '',
        ),
      ),
    );
  }
}

class _PickerBox extends StatelessWidget {
  const _PickerBox({
    required this.label,
    required this.icon,
    required this.value,
    required this.onTap,
    this.trailing = AppIcons.chevronDown,
  });

  final String label;
  final String icon;

  /// `null` = not chosen yet.
  final String? value;
  final VoidCallback onTap;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label, ${value ?? 'not set'}',
      excludeSemantics: true,
      child: _FieldBox(
        icon: icon,
        label: label,
        trailing: trailing,
        onTap: onTap,
        child: Text(
          value ?? 'Select',
          style: AppText.body(
            size: 13.5,
            color: value == null
                ? AppColors.textSecondary
                : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// Fashion Interests: tick any (none is fine for the app; the server asks
/// for at least one when saving).
class _InterestsSheet extends StatefulWidget {
  const _InterestsSheet({required this.selected, this.needOne = false});

  final Set<FashionInterest> selected;

  /// Opened by a save that needs at least one: says so, and Done stays
  /// off until one is picked.
  final bool needOne;

  @override
  State<_InterestsSheet> createState() => _InterestsSheetState();
}

class _InterestsSheetState extends State<_InterestsSheet> {
  late final Set<FashionInterest> _picked = {...widget.selected};

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fashion Interests',
              style: AppText.heading(
                size: 20,
                weight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pick what you like. We show you designers that match.',
              style: AppText.body(size: 12.5, color: AppColors.textSecondary),
            ),
            if (widget.needOne) ...[
              const SizedBox(height: 10),
              Text(
                'Pick at least one to save your profile.',
                style: AppText.body(
                  size: 12.5,
                  weight: FontWeight.w600,
                  color: AppColors.error,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final i in FashionInterest.values)
                  FilterChip(
                    label: Text(
                      i.label,
                      style: AppText.body(
                        size: 13,
                        weight: FontWeight.w500,
                        color: _picked.contains(i)
                            ? AppColors.onPrimary
                            : AppColors.textPrimary,
                      ),
                    ),
                    backgroundColor: AppColors.surface,
                    selectedColor: AppColors.primary,
                    checkmarkColor: AppColors.onPrimary,
                    side: BorderSide(
                      color: _picked.contains(i)
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                    selected: _picked.contains(i),
                    onSelected: (on) =>
                        setState(() => on ? _picked.add(i) : _picked.remove(i)),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            AccountButton(
              label: widget.needOne ? 'Save' : 'Done',
              onTap: widget.needOne && _picked.isEmpty
                  ? null
                  : () => Navigator.of(context).pop(_picked),
            ),
          ],
        ),
      ),
    );
  }
}
