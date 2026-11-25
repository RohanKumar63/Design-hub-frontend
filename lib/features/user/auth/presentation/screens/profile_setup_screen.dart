import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/utils/names.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/fit_scroll.dart';
import '../../../../auth/presentation/widgets/auth_form_widgets.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../account/domain/user_account.dart';

/// Data carried over from the sign-up screen.
class ProfileSetupArgs {
  const ProfileSetupArgs({this.name = '', this.email = ''});

  final String name;
  final String email;
}

enum _Gender { male, female, preferNot }

class _Interest {
  const _Interest(this.interest, this.iconAsset);

  final FashionInterest interest;
  final String iconAsset;

  String get label => interest.label;
}

// TODO(confirm): Ethnic Wear / Indo-Western use a placeholder circle-x icon in Figma.
const _interests = [
  _Interest(FashionInterest.ethnicWear, AppIcons.sparkles),
  _Interest(FashionInterest.westernWear, AppIcons.shirt),
  _Interest(FashionInterest.indoWestern, AppIcons.gem),
  _Interest(FashionInterest.bridalWear, AppIcons.bellRing),
  _Interest(FashionInterest.customDesign, AppIcons.scissors),
];

/// Step 4: tell us about yourself (Figma 49:115).
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key, this.args = const ProfileSetupArgs()});

  final ProfileSetupArgs args;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  late final TextEditingController _name = TextEditingController(
    text: widget.args.name,
  );
  _Gender? _gender;
  final Set<String> _selected = {'Ethnic Wear'};
  // The city the account already has; the list comes from the backend.
  String _city = Session.city;
  List<String> _cities = const [];
  bool _agreed = true;
  bool _busy = false;

  /// Loaded when the picker is first opened.
  Future<void> _loadCities() async {
    try {
      final cities = await Services.instance.userAccount.loadCities();
      if (mounted) setState(() => _cities = cities);
    } catch (_) {
      // Tapping the city again retries.
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_busy) return;
    final name = _name.text.trim();
    // The name is optional here, but a typed one must be a real name.
    final problem = name.isEmpty ? null : nameProblem(name);
    if (problem != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(problem)));
      return;
    }
    setState(() => _busy = true);
    try {
      await Services.instance.userAccount.saveSetup(
        gender: switch (_gender) {
          _Gender.male => Gender.male,
          _Gender.female => Gender.female,
          _Gender.preferNot => Gender.preferNot,
          null => null,
        },
        city: _city,
        interests: {
          for (final i in _interests)
            if (_selected.contains(i.label)) i.interest,
        },
      );
    } on AccountException catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    }
    if (!mounted) return;
    Session.update(fullName: name.isEmpty ? null : name, city: _city);
    context.go(
      AppRoutes.success,
      extra: name.isEmpty ? 'there' : name.split(' ').first,
    );
  }

  Future<void> _pickCity() async {
    if (_cities.isEmpty) await _loadCities();
    if (!mounted || _cities.isEmpty) return;
    final city = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.authBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            for (final city in _cities)
              ListTile(
                title: Text(
                  city,
                  style: AppText.body(size: 14, color: AppColors.primaryDark),
                ),
                trailing: city == _city
                    ? const Icon(
                        Icons.check,
                        color: AppColors.primaryDark,
                        size: 18,
                      )
                    : null,
                onTap: () => Navigator.pop(context, city),
              ),
          ],
        ),
      ),
    );
    if (city != null) setState(() => _city = city);
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.args.email;
    return Scaffold(
      backgroundColor: AppColors.authBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AuthBackButton(
                    onPressed: () => context.go(AppRoutes.signup),
                    size: 24,
                  ),
                  const StepLabel('Step 4 of 4', size: 12),
                  TextButton(
                    onPressed: () =>
                        context.go(AppRoutes.success, extra: 'there'),
                    child: Text(
                      'Skip',
                      style: AppText.body(
                        size: 14,
                        weight: FontWeight.w600,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FitScroll(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tell Us About Yourself',
                      style: AppText.heading(
                        size: 32,
                        weight: FontWeight.w500,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Help us personalize your experience on Flaunze.',
                      style: AppText.body(
                        size: 14,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const _SectionLabel('Full Name'),
                    _Box(
                      child: Row(
                        children: [
                          AppIcon(
                            AppIcons.user,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _name,
                              keyboardType: TextInputType.name,
                              inputFormatters: [
                                LengthLimitingTextInputFormatter(maxNameLength),
                              ],
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.name],
                              style: AppText.body(
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                hintText: 'Your full name',
                                hintStyle: AppText.body(
                                  size: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const _SectionLabel('Email Address'),
                    _Box(
                      child: Row(
                        children: [
                          AppIcon(
                            AppIcons.mail,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              email.isEmpty ? 'Not provided' : email,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          if (email.isNotEmpty) const _VerifiedBadge(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const _SectionLabel('Gender'),
                    Row(
                      children: [
                        Expanded(
                          child: _GenderOption(
                            label: 'Male',
                            selected: _gender == _Gender.male,
                            onTap: () => setState(() => _gender = _Gender.male),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _GenderOption(
                            label: 'Female',
                            selected: _gender == _Gender.female,
                            onTap: () =>
                                setState(() => _gender = _Gender.female),
                          ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 104,
                          child: _GenderOption(
                            label: 'Prefer not to say',
                            fontSize: 8,
                            selected: _gender == _Gender.preferNot,
                            onTap: () =>
                                setState(() => _gender = _Gender.preferNot),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const _SectionLabel('What are you interested in?'),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final item in _interests)
                          _InterestChip(
                            item: item,
                            selected: _selected.contains(item.label),
                            onTap: () => setState(() {
                              if (!_selected.remove(item.label)) {
                                _selected.add(item.label);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const _SectionLabel('Location'),
                    GestureDetector(
                      onTap: _pickCity,
                      behavior: HitTestBehavior.opaque,
                      child: _Box(
                        child: Row(
                          children: [
                            AppIcon(AppIcons.mapPin, width: 18, height: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _city,
                                style: AppText.body(
                                  size: 14,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                            AppIcon(
                              AppIcons.chevronDown,
                              width: 18,
                              height: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppCheckbox(
                            value: _agreed,
                            onChanged: (v) => setState(() => _agreed = v),
                            tickAsset: AppIcons.check,
                            tickSize: 12,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'I agree to receive recommendations, offers and updates from Flaunze.',
                              style: AppText.body(
                                size: 11,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    AppButton(
                      label: 'Continue',
                      iconAsset: AppIcons.arrowRight,
                      height: 54,
                      radius: 100,
                      labelStyle: AppText.body(
                        size: 15,
                        weight: FontWeight.w600,
                        color: AppColors.authBackground,
                      ),
                      loading: _busy,
                      onPressed: _continue,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: AppText.body(
        size: 12,
        weight: FontWeight.w600,
        color: AppColors.primaryDark,
      ),
    ),
  );
}

class _Box extends StatelessWidget {
  const _Box({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    constraints: const BoxConstraints(minHeight: 44),
    decoration: BoxDecoration(
      color: AppColors.authBackground,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );
}

class _VerifiedBadge extends StatelessWidget {
  const _VerifiedBadge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
      color: AppColors.successBg,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Verified',
          style: AppText.body(
            size: 10,
            weight: FontWeight.w600,
            color: AppColors.success,
          ),
        ),
        const SizedBox(width: 4),
        AppIcon(AppIcons.check, size: 10, color: AppColors.success),
      ],
    ),
  );
}

class _GenderOption extends StatelessWidget {
  const _GenderOption({
    required this.label,
    required this.selected,
    required this.onTap,
    this.fontSize = 11,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.authBackground,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(AppIcons.user, width: 14, height: 14, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppText.body(
                      size: fontSize,
                      weight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: color,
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

class _InterestChip extends StatelessWidget {
  const _InterestChip({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _Interest item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.authBackground : AppColors.primaryDark;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.authBackground,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(item.iconAsset, width: 14, height: 14, color: color),
              const SizedBox(width: 6),
              Text(
                item.label,
                style: AppText.body(
                  size: 11,
                  weight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
