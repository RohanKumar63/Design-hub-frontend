import 'deactivate_account_screen.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../core/config/api_config.dart';
import '../../../../../core/session/session.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_decor.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_messenger.dart';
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

  /// The word the designer must type to unlock the button (kept for reference).
  static const confirmWord = 'DELETE';

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  AccountSettingsRepository get _repository =>
      widget.repository ?? Services.instance.accountSettings;

  final _password = TextEditingController();
  bool _understood = false;
  bool _hidePassword = true;
  bool _deleting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  bool get _canDelete => _understood && _password.text.isNotEmpty;

  Future<void> _delete() async {
    if (!_understood || _deleting) return;
    if (_password.text.isEmpty) {
      setState(() => _error = 'Password is required to delete your account');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      final message = await _repository.deleteAccount(
        password: _password.text,
      );
      if (!mounted) return;
      Session.signOut();
      context.go(AppRoutes.welcome);
      showAppSnackBar(message, duration: const Duration(seconds: 6));
    } catch (e) {
      if (!mounted) return;
      if (!Session.isSignedIn) {
        context.go(AppRoutes.welcome);
        showAppSnackBar(
          e is AccountException
              ? e.message
              : 'Your session has expired. Please log in again.',
          isError: true,
        );
        return;
      }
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
                    onDownload:
                        ApiConfig.useMockData || widget.repository != null
                        ? () => requestDesignerDataExport(context)
                        : null,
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
                                  'I understand that my account and all data '
                                  'will be permanently deleted after 3 days '
                                  'unless I log back in. ',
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
                    padding: const EdgeInsets.only(left: 12, right: 4),
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: AppDecor.cardShadows,
                    ),
                    child: TextField(
                      controller: _password,
                      obscureText: _hidePassword,
                      autofillHints: const [AutofillHints.password],
                      autocorrect: false,
                      enableSuggestions: false,
                      onChanged: (_) {
                        if (_error != null) setState(() => _error = null);
                      },
                      onSubmitted: (_) => _delete(),
                      style: AppText.body(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: 'Enter your current password to confirm',
                        hintStyle: AppText.body(
                          size: 12,
                          weight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                        suffixIcon: IconButton(
                          tooltip: _hidePassword
                              ? 'Show password'
                              : 'Hide password',
                          onPressed: () =>
                              setState(() => _hidePassword = !_hidePassword),
                          icon: AppIcon(
                            _hidePassword ? AppIcons.eye : AppIcons.eyeOff,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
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
                  'Permanent deletion in 3 days',
                  style: AppText.body(
                    size: 12,
                    weight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your account and all data will be permanently deleted after '
                  '3 days. Logging back in within 3 days will cancel the '
                  'deletion and restore your account.',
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
  const _Alternatives({required this.onDeactivate, this.onDownload});

  final VoidCallback onDeactivate;
  final VoidCallback? onDownload;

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
          if (onDownload != null) ...[
            const SizedBox(height: 12),
            _AltRow(
              icon: AppIcons.download,
              title: 'Download Your Data',
              subtitle:
                  'Get a copy of your data before deleting your account.',
              onTap: onDownload!,
            ),
          ],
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
