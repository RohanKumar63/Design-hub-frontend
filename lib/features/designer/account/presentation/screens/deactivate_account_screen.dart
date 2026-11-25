import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/widgets/confirm_dialog.dart';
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
  bool _busy = false;
  String? _error;

  Future<void> _deactivate() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Deactivate your account?',
      message:
          'Your store will be hidden and new bookings paused until you log '
          'back in. Confirmed bookings stay as they are.',
      confirmLabel: 'Deactivate',
      cancelLabel: 'Keep active',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Services.instance.accountSettings.deactivateAccount(
        reason: _reason!,
      );
      if (!mounted) return;
      Session.signOut();
      context.go(AppRoutes.designerLogin);
    } on AccountException catch (e) {
      if (mounted) setState(() => _error = e.message);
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
    return SimplePage(
      title: 'Deactivate Account',
      subtitle:
          'Take a break without losing anything. Log in again any time '
          'to reactivate.',
      inDesignerShell: true,
      bottom: PageButton(
        label: 'Deactivate account',
        danger: true,
        busy: _busy,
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
        if (_error != null)
          Text(_error!, style: AppText.body(size: 13, color: AppColors.error)),
      ],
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
