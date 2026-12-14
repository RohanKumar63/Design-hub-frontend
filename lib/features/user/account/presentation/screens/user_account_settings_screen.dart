import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/widgets/discard_guard.dart';
import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/constants/app_images.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_messenger.dart';
import '../../domain/user_account.dart';
import '../widgets/account_widgets.dart';

/// USER: Account Settings (Figma 788:22875), opened from Profile → Account
/// Settings: security, privacy and deleting the account.
class UserAccountSettingsScreen extends StatelessWidget {
  const UserAccountSettingsScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final UserAccountRepository? repository;

  Future<void> _deleteAccount(BuildContext context) async {
    final message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _DeleteAccountSheet(
        repository: repository ?? Services.instance.userAccount,
      ),
    );
    if (message == null || !context.mounted) return;
    // The deletion is scheduled: clear local tokens/session and return to Welcome.
    Session.signOut();
    context.go(AppRoutes.welcome);
    showAppSnackBar(message, duration: const Duration(seconds: 6));
  }

  @override
  Widget build(BuildContext context) {
    // TODO(confirm): these pages are not designed yet.
    return AccountPage(
      art: Positioned(
        top: 0,
        right: 6,
        child: SvgPicture.asset(AppImages.leafAccount, height: 126),
      ),
      children: [
        const AccountTitle(
          title: 'Account Settings',
          subtitle:
              'Manage your security, connected accounts and app preferences.',
          rightInset: 70,
        ),
        const SizedBox(height: 24),
        const AccountSection('Security'),
        AccountCard(
          children: [
            AccountRow(
              icon: AppIcons.lock,
              title: 'Change Password',
              subtitle: 'Update your password regularly.',
              onTap: () => context.push(AppRoutes.userChangePassword),
            ),
            AccountRow(
              icon: AppIcons.clock,
              title: 'Login Activity',
              subtitle: 'Review your recent sign-ins and active devices.',
              onTap: () => context.push(AppRoutes.loginActivity),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const AccountSection('Privacy'),
        AccountCard(
          children: [
            AccountRow(
              icon: AppIcons.shieldUser,
              title: 'Data & Privacy',
              subtitle: 'Manage your data, permissions and app usage.',
              onTap: () => context.push(AppRoutes.dataPrivacy),
            ),
            AccountRow(
              icon: AppIcons.eyeOff,
              title: 'App Permissions',
              subtitle: 'Control what information the app can access.',
              // Location is the permission the app uses today.
              onTap: () => context.push(AppRoutes.userLocation),
            ),
            AccountRow(
              icon: AppIcons.userX,
              title: 'Blocked Designers',
              subtitle: 'View and unblock designers you have blocked.',
              onTap: () => context.push(AppRoutes.userBlockedStores),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const AccountSection('Account Management'),
        AccountCard(
          color: AppColors.errorBg,
          border: false,
          children: [
            AccountRow(
              icon: AppIcons.trash2,
              title: 'Delete Account',
              subtitle: 'Permanently delete your account and all data.',
              danger: true,
              onTap: () => _deleteAccount(context),
            ),
          ],
        ),
      ],
    );
  }
}

/// Explains what is lost and asks for the password. Pops `true` once the
/// account is deleted.
class _DeleteAccountSheet extends StatefulWidget {
  const _DeleteAccountSheet({required this.repository});

  final UserAccountRepository repository;

  @override
  State<_DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<_DeleteAccountSheet> {
  final _password = TextEditingController();
  bool _hidden = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_password.text.isEmpty) {
      return setState(
        () => _error = 'Password is required to delete your account',
      );
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final message = await widget.repository.deleteAccount(
        password: _password.text,
      );
      if (mounted) Navigator.pop(context, message);
    } on AccountException catch (e) {
      if (!mounted) return;
      if (!Session.isSignedIn) {
        Navigator.pop(context);
        context.go(AppRoutes.welcome);
        showAppSnackBar(e.message, isError: true);
        return;
      }
      setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not delete. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          22,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Delete your account?',
              style: AppText.heading(
                size: 20,
                weight: FontWeight.w600,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your account and all data will be permanently deleted after '
              '3 days. Logging back in within 3 days will cancel the deletion '
              'and restore your account.',
              style: AppText.body(
                size: 13,
                color: AppColors.textBody,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _password,
              obscureText: _hidden,
              autofillHints: const [AutofillHints.password],
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _delete(),
              style: AppText.body(size: 13.5, color: AppColors.textPrimary),
              decoration: InputDecoration(
                labelText: 'Current password',
                errorText: _error,
                errorMaxLines: 2,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                suffixIcon: IconButton(
                  tooltip: _hidden ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => _hidden = !_hidden),
                  icon: AppIcon(
                    _hidden ? AppIcons.eye : AppIcons.eyeOff,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            AccountButton(
              label: 'Delete Account',
              color: AppColors.error,
              busy: _busy,
              onTap: _delete,
            ),
            const SizedBox(height: 4),
            Center(
              child: TextButton(
                onPressed: _busy ? null : () => Navigator.pop(context),
                child: Text(
                  'Keep my account',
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
    );
  }
}

/// USER: Change Password, opened from Account Settings.
class UserChangePasswordScreen extends StatefulWidget {
  const UserChangePasswordScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final UserAccountRepository? repository;

  @override
  State<UserChangePasswordScreen> createState() =>
      _UserChangePasswordScreenState();
}

class _UserChangePasswordScreenState extends State<UserChangePasswordScreen> {
  UserAccountRepository get _repository =>
      widget.repository ?? Services.instance.userAccount;

  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _submitted = false;
  bool _busy = false;
  String? _serverError;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? get _currentError =>
      _current.text.isEmpty ? 'Enter your current password' : null;
  String? get _nextError => _next.text.length < minPasswordLength
      ? 'Use at least $minPasswordLength characters'
      : _next.text.length > 128
      ? 'Use at most 128 characters'
      : _next.text == _current.text
      ? 'Choose a different password'
      : null;
  String? get _confirmError =>
      _confirm.text != _next.text ? 'Passwords do not match' : null;

  Future<void> _save() async {
    setState(() {
      _submitted = true;
      _serverError = null;
    });
    if ([_currentError, _nextError, _confirmError].any((e) => e != null)) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await _repository.changePassword(
        current: _current.text,
        next: _next.text,
      );
      if (!mounted) return;
      accountToast(context, 'Password updated');
      _done = true;
      accountBack(context);
    } on AccountException catch (e) {
      if (!mounted) return;
      if (!Session.isSignedIn) {
        context.go(AppRoutes.welcome);
        showAppSnackBar(e.message, isError: true);
        return;
      }
      setState(() => _serverError = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _serverError = 'Could not update. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Saved: leaving no longer asks about unsaved changes.
  bool _done = false;

  bool get _dirty =>
      !_done && [_current, _next, _confirm].any((c) => c.text.isNotEmpty);

  void _leave() =>
      leaveForm(context, isDirty: _dirty, onLeave: () => accountBack(context));

  @override
  Widget build(BuildContext context) {
    String? show(String? e) => _submitted ? e : null;
    return DiscardGuard(
      isDirty: () => _dirty,
      onLeave: () => accountBack(context),
      child: AccountPage(
        onBack: _leave,
        children: [
          const AccountTitle(
            title: 'Change Password',
            subtitle: 'Choose a strong password you do not use elsewhere.',
          ),
          const SizedBox(height: 22),
          _PasswordField(
            label: 'Current Password',
            controller: _current,
            autofill: AutofillHints.password,
            error: show(_currentError) ?? _serverError,
            onChanged: () => setState(() => _serverError = null),
          ),
          const SizedBox(height: 12),
          _PasswordField(
            label: 'New Password',
            controller: _next,
            autofill: AutofillHints.newPassword,
            error: show(_nextError),
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 12),
          _PasswordField(
            label: 'Confirm New Password',
            controller: _confirm,
            autofill: AutofillHints.newPassword,
            onDone: _busy ? null : _save,
            error: show(_confirmError),
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 20),
          AccountButton(
            label: 'Update Password',
            arrow: true,
            busy: _busy,
            onTap: _save,
          ),
        ],
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.label,
    required this.controller,
    required this.error,
    required this.onChanged,
    required this.autofill,
    this.onDone,
  });

  final String label;
  final TextEditingController controller;
  final String? error;
  final VoidCallback onChanged;
  final String autofill;

  /// Set on the last field: the keyboard's Done key saves.
  final VoidCallback? onDone;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: _hidden,
      autofillHints: [widget.autofill],
      textInputAction: widget.onDone == null
          ? TextInputAction.next
          : TextInputAction.done,
      onSubmitted: widget.onDone == null ? null : (_) => widget.onDone!(),
      onChanged: (_) => widget.onChanged(),
      style: AppText.body(size: 13.5, color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: widget.label,
        errorText: widget.error,
        prefixIcon: const Padding(
          padding: EdgeInsets.all(12),
          child: AppIcon(AppIcons.lock, size: 20, color: AppColors.primary),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(9)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        suffixIcon: IconButton(
          tooltip: _hidden ? 'Show password' : 'Hide password',
          onPressed: () => setState(() => _hidden = !_hidden),
          icon: AppIcon(
            _hidden ? AppIcons.eye : AppIcons.eyeOff,
            size: 18,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
