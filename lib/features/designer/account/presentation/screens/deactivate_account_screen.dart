import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_messenger.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../../../../core/network/api_json.dart';
import '../../domain/account_settings.dart';

/// DESIGNER: Delete Account → Deactivate instead. Hides the store and
/// pauses new bookings until the designer logs back in; nothing is deleted.
class DeactivateAccountScreen extends StatefulWidget {
  const DeactivateAccountScreen({super.key});

  static const reasons = [
    'Taking a break',
    'Too many booking requests',
    'Moving my studio',
    'Not getting enough clients',
    'Other',
  ];

  @override
  State<DeactivateAccountScreen> createState() =>
      _DeactivateAccountScreenState();
}

class _DeactivateAccountScreenState extends State<DeactivateAccountScreen> {
  String? _reason;

  Future<void> _deactivate() async {
    final deactivated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _DeactivateConfirmSheet(reason: _reason!),
    );
    if (deactivated != true || !mounted) return;
    Session.signOut();
    context.go(AppRoutes.designerLogin);
    showAppSnackBar(
      'Your account has been deactivated. Log in again any time to reactivate.',
      duration: const Duration(seconds: 5),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Deactivate Account',
      subtitle:
          'Take a break without losing anything. Log in again any time '
          'to reactivate.',
      inDesignerShell: true,
      bottom: PageButton(
        label: 'Deactivate account',
        danger: true,
        onPressed: _reason == null ? null : _deactivate,
      ),
      children: [
        const PageCard(
          color: AppColors.surfaceVariant,
          child: Column(
            children: [
              InfoRow(
                icon: AppIcons.store,
                title: 'Your store is hidden',
                detail: 'Customers cannot find or book you.',
              ),
              InfoRow(
                icon: AppIcons.calendar,
                title: 'Confirmed bookings stay',
                detail: 'Keep or reschedule them with your clients.',
              ),
              InfoRow(
                icon: AppIcons.shieldCheck,
                title: 'Nothing is deleted',
                detail: 'Posts, reels, collection and reviews are kept.',
              ),
            ],
          ),
        ),
        const PageSection('Why are you leaving?'),
        RadioGroup<String>(
          groupValue: _reason,
          onChanged: (v) => setState(() => _reason = v),
          child: Column(
            children: [
              for (final r in DeactivateAccountScreen.reasons)
                RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  value: r,
                  title: Text(
                    r,
                    style: AppText.body(size: 14, color: AppColors.textPrimary),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DeactivateConfirmSheet extends StatefulWidget {
  const _DeactivateConfirmSheet({required this.reason});

  final String reason;

  @override
  State<_DeactivateConfirmSheet> createState() =>
      _DeactivateConfirmSheetState();
}

class _DeactivateConfirmSheetState extends State<_DeactivateConfirmSheet> {
  final _password = TextEditingController();
  bool _hidden = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_password.text.isEmpty) {
      return setState(
        () => _error = 'Password is required to deactivate your account',
      );
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Services.instance.accountSettings.deactivateAccount(
        reason: widget.reason,
        password: _password.text,
      );
      if (mounted) Navigator.pop(context, true);
    } on AccountException catch (e) {
      if (!mounted) return;
      if (!Session.isSignedIn) {
        Navigator.pop(context);
        context.go(AppRoutes.designerLogin);
        showAppSnackBar(e.message, isError: true);
        return;
      }
      setState(() => _error = e.message);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = errorMessage(
            e,
            'Could not deactivate your account. Try again.',
          ),
        );
      }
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
              'Deactivate your account?',
              style: AppText.heading(
                size: 20,
                weight: FontWeight.w600,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your store will be hidden and new bookings paused until you log '
              'back in. Enter your password to confirm.',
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
              onSubmitted: (_) => _confirm(),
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
            PageButton(
              label: 'Deactivate account',
              danger: true,
              busy: _busy,
              onPressed: _confirm,
            ),
            const SizedBox(height: 4),
            Center(
              child: TextButton(
                onPressed: _busy ? null : () => Navigator.pop(context),
                child: Text(
                  'Keep active',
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

/// Delete Account → Download Your Data: asks for a copy, emailed when
/// ready.
Future<void> requestDesignerDataExport(BuildContext context) async {
  try {
    final email = await Services.instance.accountSettings.requestDataExport();
    if (!context.mounted) return;
    showPageToast(
      context,
      'Request received. We will email your data to $email within 48 hours.',
    );
  } on AccountException catch (e) {
    if (context.mounted) showPageToast(context, e.message);
  } catch (e) {
    if (context.mounted) {
      showPageToast(
        context,
        errorMessage(e, 'Could not request your data. Try again.'),
      );
    }
  }
}
