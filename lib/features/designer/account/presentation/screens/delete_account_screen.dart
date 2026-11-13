import 'deactivate_account_screen.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../core/session/session.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_decor.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../auth/presentation/widgets/auth_form_widgets.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../domain/account_settings.dart';
import '../widgets/settings_widgets.dart';

/// What deleting the account removes. Fixed product copy, not backend data.
const _deletedItems = [
  (
    AppIcons.user,
    'Your Profile',
    'Your personal information, bio, profile photo and social links.',
  ),
  (
    AppIcons.briefcase,
    'Your New Arrivals',
    'All new arrival listings, pricing and related information.',
  ),
  (
    AppIcons.layoutGrid,
    'Your Collection',
    'All uploaded images and collection items.',
  ),
  (AppIcons.calendar, 'Booking History', 'All past and upcoming bookings.'),
  (
    AppIcons.star,
    'Reviews & Ratings',
    'All reviews, ratings and client feedback.',
  ),
  (
    AppIcons.settings,
    'Account Settings',
    'Your preferences, notifications and other settings.',
  ),
];

/// DESIGNER: permanently delete the account (Figma 124:1070).
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final AccountSettingsRepository? repository;

  /// The word the designer must type to unlock the button.
  static const confirmWord = 'DELETE';

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  AccountSettingsRepository get _repository =>
      widget.repository ?? Services.instance.accountSettings;

  final _confirm = TextEditingController();
  bool _understood = false;
  bool _deleting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _confirm.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _confirm.dispose();
    super.dispose();
  }

  bool get _canDelete =>
      _understood && _confirm.text.trim() == DeleteAccountScreen.confirmWord;

  Future<void> _delete() async {
    if (!_canDelete || _deleting) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await _repository.deleteAccount();
      // TODO(confirm): clear the real session/token once auth is wired.
      if (!mounted) return;
      Session.signOut();
      context.go(AppRoutes.designerAccountDeleted);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _deleting = false;
        _error = e is AccountException
            ? e.message
            : 'Could not delete your account. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SettingsHeader(
              onBack: () =>
                  popOr(context, () => context.go(AppRoutes.designerAccount)),
              color: AppColors.primary,
              showLogo: true,
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  designerNavClearance(context),
                ),
                children: [
                  const SettingsTitle(
                    title: 'Delete Account',
                    subtitle:
                        "We're sorry to see you go. Please read the "
                        'information below carefully before deleting your '
                        'account.',
                    titleColor: AppColors.primary,
                    subtitleColor: AppColors.textSecondary,
                    titleSize: 28,
                    subtitleSize: 12,
                  ),
                  const SizedBox(height: 20),
                  const _Warning(),
                  const SizedBox(height: 20),
                  Text(
                    'What will be deleted?',
                    style: AppText.body(
                      size: 14,
                      weight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const _DeletedList(),
                  const SizedBox(height: 20),
                  _Alternatives(
                    onDeactivate: () =>
                        context.push(AppRoutes.designerDeactivate),
                    onDownload: () => requestDesignerDataExport(context),
                  ),
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: () => setState(() => _understood = !_understood),
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppCheckbox(
                          value: _understood,
                          onChanged: (v) => setState(() => _understood = v),
                          size: 20,
                          tickSize: 12,
                          color: AppColors.primary,
                          fillColor: AppColors.surface,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              text:
                                  'I understand that this action is permanent '
                                  'and cannot be undone. ',
                              style: AppText.body(
                                size: 11,
                                weight: FontWeight.w500,
                                color: AppColors.primary,
                                height: 1.4,
                              ),
                              children: [
                                TextSpan(
                                  text: '*',
                                  style: AppText.body(
                                    size: 11,
                                    weight: FontWeight.w700,
                                    color: AppColors.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: AppDecor.cardShadows,
                    ),
                    child: TextField(
                      controller: _confirm,
                      textCapitalization: TextCapitalization.characters,
                      autocorrect: false,
                      enableSuggestions: false,
                      onSubmitted: (_) => _delete(),
                      style: AppText.body(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText:
                            'Please type "${DeleteAccountScreen.confirmWord}" '
                            'to confirm',
                        hintStyle: AppText.body(
                          size: 12,
                          weight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: AppText.body(size: 12.5, color: AppColors.error),
                    ),
                  ],
                  const SizedBox(height: 12),
                  // Stays dimmed until the box is ticked and DELETE is typed.
                  SettingsButton(
                    label: 'Delete My Account',
                    icon: AppIcons.trash2,
                    color: AppColors.error,
                    height: 48,
                    loading: _deleting,
                    onPressed: _canDelete ? _delete : null,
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

class _Warning extends StatelessWidget {
  const _Warning();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.errorBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconDot(
            icon: AppIcons.trash2,
            size: 36,
            iconSize: 18,
            background: AppColors.surface,
            color: AppColors.error,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'This action cannot be undone',
                  style: AppText.body(
                    size: 12,
                    weight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Once you delete your account, all your data will be '
                  'permanently removed from our system and cannot be '
                  'recovered.',
                  style: AppText.body(
                    size: 11,
                    weight: FontWeight.w500,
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

class _DeletedList extends StatelessWidget {
  const _DeletedList();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppDecor.cardShadows,
      ),
      child: Column(
        children: [
          for (var i = 0; i < _deletedItems.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: AppColors.divider),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  IconDot(
                    icon: _deletedItems[i].$1,
                    size: 36,
                    iconSize: 18,
                    background: AppColors.surface,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _deletedItems[i].$2,
                          style: AppText.body(
                            size: 14,
                            weight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _deletedItems[i].$3,
                          style: AppText.body(
                            size: 11,
                            weight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Alternatives extends StatelessWidget {
  const _Alternatives({required this.onDeactivate, required this.onDownload});

  final VoidCallback onDeactivate;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Before you delete your account',
            style: AppText.body(
              size: 13,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'You might want to consider these options instead:',
            style: AppText.body(
              size: 11,
              weight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          _AltRow(
            icon: AppIcons.circlePause,
            title: 'Deactivate Account',
            subtitle:
                'Temporarily hide your profile. You can reactivate it anytime.',
            onTap: onDeactivate,
          ),
          const SizedBox(height: 12),
          _AltRow(
            icon: AppIcons.download,
            title: 'Download Your Data',
            subtitle: 'Get a copy of your data before deleting your account.',
            onTap: onDownload,
          ),
        ],
      ),
    );
  }
}

class _AltRow extends StatelessWidget {
  const _AltRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              IconDot(
                icon: icon,
                size: 36,
                iconSize: 18,
                background: AppColors.primaryLight,
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.body(
                        size: 13,
                        weight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 11,
                        weight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const AppIcon(
                AppIcons.chevronRight,
                size: 16,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
