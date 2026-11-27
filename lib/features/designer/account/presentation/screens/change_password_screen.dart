import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/widgets/discard_guard.dart';
import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/auth_config.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_messenger.dart';
import '../../../../auth/presentation/widgets/auth_form_widgets.dart';
import '../../../common/presentation/widgets/designer_field.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../domain/account_settings.dart';
import '../widgets/settings_widgets.dart';

/// DESIGNER: change the account password (Figma 124:891).
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final AccountSettingsRepository? repository;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  AccountSettingsRepository get _repository =>
      widget.repository ?? Services.instance.accountSettings;

  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  final _hidden = {'current': true, 'new': true, 'confirm': true};
  Map<String, String> _errors = {};
  bool _signOutOthers = false;
  bool _saving = false;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _back() => popOr(context, () => context.go(AppRoutes.designerAccount));

  /// Saved: leaving no longer asks about unsaved changes.
  bool _done = false;

  bool get _dirty =>
      !_done && [_current, _new, _confirm].any((c) => c.text.isNotEmpty);

  void _leave() => leaveForm(context, isDirty: _dirty, onLeave: _back);

  bool _validate() {
    final e = <String, String>{};
    if (_current.text.isEmpty) e['current'] = 'Enter your current password';
    if (_new.text.length < AuthConfig.minPasswordLength) {
      e['new'] = 'Use at least ${AuthConfig.minPasswordLength} characters';
    } else if (_new.text.length > 128) {
      e['new'] = 'Use at most 128 characters';
    } else if (_new.text == _current.text) {
      e['new'] = 'Choose a password different from the current one';
    }
    if (_confirm.text != _new.text) e['confirm'] = 'Passwords do not match';
    setState(() => _errors = e);
    return e.isEmpty;
  }

  Future<void> _submit() async {
    if (_saving || !_validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await _repository.changePassword(
        currentPassword: _current.text,
        newPassword: _new.text,
        signOutOtherDevices: _signOutOthers,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Password updated')));
      _done = true;
      _back();
    } on AccountException catch (e) {
      if (!mounted) return;
      if (!Session.isSignedIn) {
        context.go(AppRoutes.welcome);
        showAppSnackBar(e.message, isError: true);
        return;
      }
      // A wrong current password is shown on that field.
      setState(() => _errors = {'current': e.message});
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _errors = {'form': 'Could not update your password. Try again.'},
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    String key,
    String label,
    String hint,
    TextEditingController c,
  ) {
    return DesignerField(
      label: label,
      hint: hint,
      controller: c,
      style: DesignerFieldStyle.password,
      iconAsset: AppIcons.lock,
      isRequired: true,
      obscure: _hidden[key]!,
      onToggleObscure: () => setState(() => _hidden[key] = !_hidden[key]!),
      autofillHints: [
        key == 'current' ? AutofillHints.password : AutofillHints.newPassword,
      ],
      textInputAction: key == 'confirm'
          ? TextInputAction.done
          : TextInputAction.next,
      onSubmitted: key == 'confirm' ? (_) => _submit() : null,
      errorText: _errors[key],
      onChanged: (_) {
        if (_errors.containsKey(key)) setState(() => _errors.remove(key));
      },
    );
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
              SettingsHeader(onBack: _leave, color: AppColors.primary),
              Expanded(
                child: AutofillGroup(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      24,
                      16,
                      24,
                      designerNavClearance(context),
                    ),
                    children: [
                      const SettingsTitle(
                        title: 'Change Password',
                        subtitle:
                            'Keep your account secure with a strong password.',
                        titleColor: AppColors.primary,
                        subtitleColor: AppColors.textSecondary,
                        subtitleSize: 14,
                      ),
                      const SizedBox(height: 20),
                      const _InfoPanel(
                        icon: AppIcons.shieldUser,
                        iconSize: 38,
                        title: 'Your Security Matters',
                        body:
                            'Use a strong and unique password to protect your '
                            'account and personal information.',
                      ),
                      const SizedBox(height: 20),
                      _field(
                        'current',
                        'Current Password',
                        'Enter your current password',
                        _current,
                      ),
                      const SizedBox(height: 18),
                      _field(
                        'new',
                        'New Password',
                        'Enter your new password',
                        _new,
                      ),
                      const SizedBox(height: 18),
                      _field(
                        'confirm',
                        'Confirm New Password',
                        'Confirm your new password',
                        _confirm,
                      ),
                      const SizedBox(height: 18),
                      _SignOutOthers(
                        value: _signOutOthers,
                        onChanged: (v) => setState(() => _signOutOthers = v),
                      ),
                      const SizedBox(height: 18),
                      if (_errors['form'] != null) ...[
                        Text(
                          _errors['form']!,
                          textAlign: TextAlign.center,
                          style: AppText.body(
                            size: 12.5,
                            color: AppColors.error,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      SettingsButton(
                        label: 'Update Password',
                        color: AppColors.primary,
                        loading: _saving,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: 20),
                      _InfoPanel(
                        icon: AppIcons.shieldAlert,
                        iconSize: 34,
                        title: 'Need Help?',
                        body:
                            "If you're having trouble changing your password, "
                            'please contact our support team.',
                        action: _SupportButton(
                          onTap: () => context.push(AppRoutes.designerSupport),
                        ),
                      ),
                    ],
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

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({
    required this.icon,
    required this.iconSize,
    required this.title,
    required this.body,
    this.action,
  });

  final String icon;
  final double iconSize;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          IconDot(
            icon: icon,
            size: iconSize,
            iconSize: iconSize > 36 ? 20 : 16,
            background: AppColors.surface,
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
                    size: action == null ? 14 : 13,
                    weight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: AppText.body(
                    size: action == null ? 12 : 11,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: 8), action!],
        ],
      ),
    );
  }
}

class _SupportButton extends StatelessWidget {
  const _SupportButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.primary),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIcon(
                AppIcons.headset,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Contact Support',
                style: AppText.body(
                  size: 11,
                  weight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignOutOthers extends StatelessWidget {
  const _SignOutOthers({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppCheckbox(
              value: value,
              onChanged: onChanged,
              size: 20,
              tickSize: 12,
              color: AppColors.primary,
              fillColor: AppColors.surface,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sign me out from all other devices',
                    style: AppText.body(
                      size: 13,
                      weight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Recommended if you're changing your password for "
                    'security reasons.',
                    style: AppText.body(
                      size: 11,
                      color: AppColors.textSecondary,
                    ),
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
