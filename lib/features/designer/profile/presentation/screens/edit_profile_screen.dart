import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/widgets/discard_guard.dart';
import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/designer_config.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/media/media_picker.dart';
import '../../../../../core/moderation/content_filter.dart';
import '../../../../../core/state/data_refresh.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/option_picker.dart';
import '../../../catalog/domain/designer_catalog_repository.dart';
import '../../../common/presentation/widgets/designer_field.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../domain/designer_profile.dart';
import '../../domain/designer_profile_repository.dart';
import '../widgets/social_icon.dart';

/// DESIGNER: edit the public profile (Figma 124:5). Opened from the Profile
/// tab; saving returns there.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    this.repository,
    this.catalog,
    this.picker = const GalleryMediaPicker(),
  });

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerProfileRepository? repository;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerCatalogRepository? catalog;
  final MediaPicker picker;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  DesignerProfileRepository get _repository =>
      widget.repository ?? Services.instance.designerProfile;
  DesignerCatalogRepository get _catalog =>
      widget.catalog ?? Services.instance.designerCatalog;

  final _name = TextEditingController();
  final _display = TextEditingController();
  final _profession = TextEditingController();
  final _location = TextEditingController();
  final _phone = TextEditingController();
  final _assistant = TextEditingController();
  final _email = TextEditingController();
  final _website = TextEditingController();
  final _bio = TextEditingController();
  final Map<SocialNetwork, TextEditingController> _social = {
    for (final n in SocialNetwork.values) n: TextEditingController(),
  };

  DesignerProfile? _original;
  PickedImage? _newAvatar;
  PickedImage? _newBanner;
  Map<String, String> _errors = {};
  String? _formError;
  bool _loading = true;
  bool _failed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _bio.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _display,
      _profession,
      _location,
      _phone,
      _assistant,
      _email,
      _website,
      _bio,
      ..._social.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final p = await _repository.loadProfile();
      if (!mounted) return;
      _name.text = p.fullName;
      _display.text = p.displayName;
      _profession.text = p.profession;
      _location.text = p.location;
      _phone.text = p.phone;
      _assistant.text = p.assistantPhone;
      _email.text = p.email;
      _website.text = p.website ?? '';
      _bio.text = p.bio;
      for (final n in SocialNetwork.values) {
        _social[n]!.text = p.socialLinks[n] ?? '';
      }
      setState(() {
        _original = p;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pickProfession() async {
    try {
      final options = await _catalog.loadProfessions();
      if (!mounted) return;
      final chosen = await showOptionPicker(
        context,
        title: 'Profession',
        options: options,
        selected: _profession.text,
      );
      if (chosen != null) setState(() => _profession.text = chosen);
    } catch (_) {
      if (mounted) _snack('Could not load the list. Try again.');
    }
  }

  Future<PickedImage?> _pickPhoto() async {
    try {
      final picked = await widget.picker.pickImages(limit: 1);
      if (picked.isEmpty || !mounted) return null;
      if (picked.first.sizeInBytes > DesignerConfig.maxImageBytes) {
        _snack('That photo is over 5 MB. Choose a smaller one.');
        return null;
      }
      return picked.first;
    } on MediaPickerException catch (e) {
      if (mounted) _snack(e.message);
      return null;
    }
  }

  Future<void> _changeAvatar() async {
    final photo = await _pickPhoto();
    if (photo != null) setState(() => _newAvatar = photo);
  }

  Future<void> _changeBanner() async {
    final photo = await _pickPhoto();
    if (photo != null) setState(() => _newBanner = photo);
  }

  /// A value is a usable link when it has a host (a scheme is added if the
  /// user left it out).
  /// A web link to a real site: http(s) and a host like `name.in`
  /// (not `.com`, `studio.`, or an ftp / other kind of link).
  static bool _validLink(String v) {
    final uri = Uri.tryParse(v.contains('://') ? v : 'https://$v');
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      return false;
    }
    return _host.hasMatch(uri.host);
  }

  static final _host = RegExp(r'^[a-z0-9-]+(\.[a-z0-9-]+)*\.[a-z]{2,}$');

  static String _normalizeLink(String v) {
    final t = v.trim();
    return t.isEmpty || t.contains('://') ? t : 'https://$t';
  }

  bool _validate() {
    final e = <String, String>{};
    if (_name.text.trim().isEmpty) {
      e['name'] = 'Enter your full name';
    }
    if (_display.text.trim().isEmpty) {
      e['display'] = 'Enter a display name';
    } else if (ContentFilter.validate(
          _display.text,
          fieldName: 'Display name',
        )
        case final err?) {
      e['display'] = err;
    }
    if (_profession.text.trim().isEmpty) {
      e['profession'] = 'Choose a profession';
    }
    if (_location.text.trim().isEmpty) e['location'] = 'Enter your location';
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    // 10 digits, or with a country code (+91…): at most 13.
    if (digits.length < 10 || digits.length > 13) {
      e['phone'] = 'Enter a valid phone number';
    }
    final assistant = _assistant.text.replaceAll(RegExp(r'\D'), '');
    if (assistant.isNotEmpty) {
      if (assistant.length < 10 || assistant.length > 13) {
        e['assistant'] = 'Enter a valid phone number';
      } else if (assistant == digits) {
        e['assistant'] = 'Use a different number from your own';
      }
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim())) {
      e['email'] = 'Enter a valid email';
    }
    if (_bio.text.trim().isEmpty) {
      e['bio'] = 'Tell clients about yourself';
    } else if (ContentFilter.validate(_bio.text, fieldName: 'Bio')
        case final err?) {
      e['bio'] = err;
    }
    final web = _website.text.trim();
    if (web.isNotEmpty && !_validLink(web)) e['website'] = 'Enter a valid link';
    for (final n in SocialNetwork.values) {
      final v = _social[n]!.text.trim();
      if (v.isNotEmpty && !_validLink(v)) {
        e['social_${n.name}'] = 'Invalid link';
      }
    }
    setState(() {
      _errors = e;
      _formError = e.isEmpty ? null : 'Please fix the highlighted fields.';
    });
    return e.isEmpty;
  }

  Future<void> _save() async {
    if (_saving || _original == null || !_validate()) return;
    setState(() {
      _saving = true;
      _formError = null;
    });
    final updated = _original!.copyWith(
      fullName: _name.text.trim(),
      displayName: _display.text.trim(),
      profession: _profession.text.trim(),
      location: _location.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
      assistantPhone: _assistant.text.trim(),
      bio: _bio.text.trim(),
      website: _normalizeLink(_website.text),
      socialLinks: {
        for (final n in SocialNetwork.values)
          if (_social[n]!.text.trim().isNotEmpty)
            n: _normalizeLink(_social[n]!.text),
      },
    );
    try {
      await _repository.saveProfile(
        updated,
        newAvatar: _newAvatar,
        newBanner: _newBanner,
      );
      DataRefresh.instance.trigger();
      if (!mounted) return;
      _snack('Profile updated');
      _done = true;
      _back();
    } on ProfileException catch (e) {
      if (mounted) setState(() => _formError = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _formError = 'Could not save your profile. Try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Saved: leaving no longer asks about unsaved changes.
  bool _done = false;

  /// Something differs from the loaded profile.
  bool get _dirty {
    final p = _original;
    if (_done || p == null) return false;
    if (_newAvatar != null || _newBanner != null) return true;
    final links = {
      for (final n in SocialNetwork.values) n: p.socialLinks[n] ?? '',
    };
    return _name.text != p.fullName ||
        _display.text != p.displayName ||
        _profession.text != p.profession ||
        _location.text != p.location ||
        _phone.text != p.phone ||
        _assistant.text != p.assistantPhone ||
        _email.text != p.email ||
        _website.text != (p.website ?? '') ||
        _bio.text != p.bio ||
        SocialNetwork.values.any((n) => _social[n]!.text != links[n]);
  }

  void _leave() => leaveForm(context, isDirty: _dirty, onLeave: _back);

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.designerAccount);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DiscardGuard(
      isDirty: () => _dirty,
      onLeave: _back,
      child: ColoredBox(
        color: AppColors.background,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: DesignerBackLink(
                    onTap: _leave,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    24,
                    12,
                    24,
                    designerNavClearance(context) + 8,
                  ),
                  children: [
                    Text(
                      'Edit Profile',
                      style: AppText.heading(
                        size: 32,
                        weight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Update your information to showcase yourself better.',
                      style: AppText.body(
                        size: 14,
                        weight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_loading)
                      const DesignerLoading(color: AppColors.primary)
                    else if (_failed)
                      DesignerMessage(
                        text: 'Could not load your profile.',
                        actionLabel: 'Retry',
                        onAction: _load,
                        color: AppColors.primary,
                      )
                    else
                      ..._form(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _form() {
    final style = DesignerFieldStyle.editProfile;
    DesignerField field(
      String key,
      String label,
      TextEditingController c, {
      String? icon,
      bool required = true,
      TextInputType? type,
    }) => DesignerField(
      label: label,
      hint: label,
      controller: c,
      style: style,
      iconAsset: icon,
      isRequired: required,
      keyboardType: type,
      errorText: _errors[key],
      onChanged: (_) {
        if (_errors.containsKey(key)) setState(() => _errors.remove(key));
      },
    );
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AvatarColumn(
            url: _original?.avatarUrl,
            picked: _newAvatar,
            onChange: _changeAvatar,
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: [
                field('name', 'Full Name', _name),
                const SizedBox(height: 16),
                field('display', 'Display Name', _display),
                const SizedBox(height: 16),
                DesignerField(
                  label: 'Profession',
                  hint: 'Select your profession',
                  controller: _profession,
                  style: style,
                  isRequired: true,
                  showChevron: true,
                  onTap: _pickProfession,
                  errorText: _errors['profession'],
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: field(
              'location',
              'Location',
              _location,
              icon: AppIcons.mapPin,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: field(
              'phone',
              'Phone Number',
              _phone,
              icon: AppIcons.phone,
              type: TextInputType.phone,
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      field(
        'assistant',
        'Assistant Number',
        _assistant,
        icon: AppIcons.headset,
        required: false,
        type: TextInputType.phone,
      ),
      const SizedBox(height: 6),
      Text(
        'Optional. A second number customers can call, e.g. your store '
        'assistant. Shown on your store page and on their bookings.',
        style: AppText.body(size: 12, color: AppColors.textSecondary),
      ),
      const SizedBox(height: 16),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: field(
              'email',
              'Email Address',
              _email,
              icon: AppIcons.mail,
              type: TextInputType.emailAddress,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: field(
              'website',
              'Website',
              _website,
              icon: AppIcons.link,
              required: false,
              type: TextInputType.url,
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
      _Bio(
        controller: _bio,
        error: _errors['bio'],
        onChanged: () {
          if (_errors.containsKey('bio')) setState(() => _errors.remove('bio'));
        },
      ),
      const SizedBox(height: 24),
      const _SectionHeader(
        title: 'Social Links (Optional)',
        subtitle: 'Add your social media profiles',
      ),
      const SizedBox(height: 12),
      for (var i = 0; i < SocialNetwork.values.length; i += 2) ...[
        if (i > 0) const SizedBox(height: 12),
        Row(
          children: [
            for (
              var j = i;
              j < i + 2 && j < SocialNetwork.values.length;
              j++
            ) ...[
              if (j > i) const SizedBox(width: 12),
              Expanded(
                child: _SocialTile(
                  network: SocialNetwork.values[j],
                  controller: _social[SocialNetwork.values[j]]!,
                  hasError: _errors.containsKey(
                    'social_${SocialNetwork.values[j].name}',
                  ),
                  onChanged: () => setState(
                    () => _errors.remove(
                      'social_${SocialNetwork.values[j].name}',
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
      const SizedBox(height: 24),
      const _SectionHeader(
        title: 'Profile Banner (Optional)',
        subtitle: 'Add a banner image to make your profile stand out.',
      ),
      const SizedBox(height: 12),
      _BannerPreview(
        url: _original?.bannerUrl,
        picked: _newBanner,
        title: _original?.bannerTitle,
        subtitle: _original?.bannerSubtitle,
        onChange: _changeBanner,
      ),
      const SizedBox(height: 12),
      Text(
        'JPG or PNG. Recommended size: 1200 x 400 px. Max 5 MB.',
        style: AppText.body(size: 11, color: AppColors.textSecondary),
      ),
      const SizedBox(height: 24),
      if (_formError != null) ...[
        Text(
          _formError!,
          textAlign: TextAlign.center,
          style: AppText.body(size: 12.5, color: AppColors.error),
        ),
        const SizedBox(height: 12),
      ],
      _SaveButton(saving: _saving, onTap: _save),
    ];
  }
}

class _AvatarColumn extends StatelessWidget {
  const _AvatarColumn({
    required this.url,
    required this.picked,
    required this.onChange,
  });

  final String? url;
  final PickedImage? picked;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 130,
      child: Column(
        children: [
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ClipOval(
                  child: picked != null
                      ? Image.memory(
                          picked!.bytes,
                          width: 120,
                          height: 120,
                          fit: BoxFit.cover,
                        )
                      : AppImage(url, width: 120, height: 120),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Semantics(
                    button: true,
                    label: 'Change photo',
                    child: GestureDetector(
                      onTap: onChange,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.background,
                            width: 3,
                          ),
                        ),
                        child: const Center(
                          child: AppIcon(
                            AppIcons.camera,
                            size: 16,
                            color: AppColors.surface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: onChange,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const AppIcon(
                      AppIcons.upload,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Change Photo',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 11,
                          weight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'JPG or PNG. Max 5 MB.',
            textAlign: TextAlign.center,
            style: AppText.body(
              size: 10,
              weight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Bio extends StatelessWidget {
  const _Bio({
    required this.controller,
    required this.error,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String? error;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final style = DesignerFieldStyle.editProfile;
    final text = AppText.body(
      size: 13,
      weight: FontWeight.w500,
      color: AppColors.textPrimary,
      height: 1.4,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(
          'Bio / About Me',
          style: style.labelStyle,
          isRequired: true,
          asteriskColor: style.asteriskColor,
        ),
        const SizedBox(height: 6),
        Container(
          constraints: const BoxConstraints(minHeight: 110),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: error != null ? AppColors.error : AppColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: controller,
                maxLength: DesignerConfig.profileBioMaxLength,
                maxLines: null,
                minLines: 3,
                style: text,
                onChanged: (_) => onChanged(),
                decoration: const InputDecoration(
                  isDense: true,
                  counterText: '',
                  border: InputBorder.none,
                  hintText: 'Tell clients about yourself',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${controller.text.length}/${DesignerConfig.profileBioMaxLength}',
                textAlign: TextAlign.right,
                style: AppText.body(size: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 6),
            child: Text(
              error!,
              style: AppText.body(size: 11.5, color: AppColors.error),
            ),
          ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppText.heading(
            size: 18,
            weight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: AppText.body(size: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _SocialTile extends StatelessWidget {
  const _SocialTile({
    required this.network,
    required this.controller,
    required this.hasError,
    required this.onChanged,
  });

  final SocialNetwork network;
  final TextEditingController controller;
  final bool hasError;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    // Figma draws 52 px, which clips two text lines; grow if needed.
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: hasError ? AppColors.error : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          SocialBadge(
            network: network,
            size: 32,
            iconSize: 18,
            tintAlpha: 0.08,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  network.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 11,
                    weight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.url,
                  maxLines: 1,
                  onChanged: (_) => onChanged(),
                  style: AppText.body(
                    size: 12,
                    weight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: 'Add link',
                    hintStyle: AppText.body(
                      size: 12,
                      weight: FontWeight.w500,
                      color: AppColors.textSecondary,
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

class _BannerPreview extends StatelessWidget {
  const _BannerPreview({
    required this.url,
    required this.picked,
    required this.title,
    required this.subtitle,
    required this.onChange,
  });

  final String? url;
  final PickedImage? picked;
  final String? title;
  final String? subtitle;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 130,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (picked != null)
              Image.memory(picked!.bytes, fit: BoxFit.cover)
            else
              AppImage(url),
            const ColoredBox(color: AppColors.scrim),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.onPrimary.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'PREVIEW',
                          style: AppText.body(
                            size: 10,
                            weight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: 'Change banner',
                        child: GestureDetector(
                          onTap: onChange,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.onPrimary.withValues(alpha: 0.8),
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: AppIcon(
                                AppIcons.camera,
                                size: 14,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title?.isNotEmpty ?? false)
                        Text(
                          title!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.heading(
                            size: 18,
                            weight: FontWeight.w700,
                            color: AppColors.surface,
                          ).copyWith(fontStyle: FontStyle.italic),
                        ),
                      if (subtitle?.isNotEmpty ?? false) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 11,
                            weight: FontWeight.w600,
                            color: AppColors.surface,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.saving, required this.onTap});

  final bool saving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(27),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.13),
            blurRadius: 8,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(27),
        child: InkWell(
          onTap: saving ? null : onTap,
          borderRadius: BorderRadius.circular(27),
          child: SizedBox(
            height: 54,
            child: Center(
              child: saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.surface,
                      ),
                    )
                  : Text(
                      'Save Changes',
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
