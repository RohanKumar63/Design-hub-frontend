import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/session/session.dart';
import '../../../../core/widgets/app_icon.dart';

/// Guests ("Skip") can browse; anything tied to an account asks them to
/// log in first. `true` = signed in, go ahead; `false` = a guest (the
/// "Log in to …" sheet was shown).
///
/// [reason] finishes "Log in to …", e.g. "like reels and earn coins".
Future<bool> requireAccount(
  BuildContext context, {
  required String reason,
}) async {
  if (!Session.isGuest) return true;
  await showLoginPrompt(context, reason: reason);
  return false;
}

/// The "Log in to …" sheet with Log in / Create account. Ends the guest
/// visit before opening the form, so the account starts fresh.
Future<void> showLoginPrompt(BuildContext context, {required String reason}) {
  final router = GoRouter.of(context);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    builder: (sheet) => LoginPromptPanel(
      reason: reason,
      onLogin: () {
        Navigator.of(sheet).pop();
        leaveGuest(router, AppRoutes.login);
      },
      onSignup: () {
        Navigator.of(sheet).pop();
        leaveGuest(router, AppRoutes.signup);
      },
    ),
  );
}

/// "Skip" on Welcome / Login: look around as a guest, starting on Home.
void browseAsGuest(BuildContext context) {
  Session.startGuest();
  context.go(AppRoutes.home);
}

/// Ends the guest visit and opens [route] (Login or Sign up).
void leaveGuest(GoRouter router, String route) {
  if (Session.isGuest) Session.signOut();
  router.go(route);
}

/// "Log in to …" with the two buttons: used by the sheet and by the
/// guest's Profile / Coins pages.
class LoginPromptPanel extends StatelessWidget {
  const LoginPromptPanel({
    super.key,
    required this.reason,
    required this.onLogin,
    required this.onSignup,
    this.padding = const EdgeInsets.fromLTRB(24, 0, 24, 20),
  });

  final String reason;
  final VoidCallback onLogin;
  final VoidCallback onSignup;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const AppIcon(
                AppIcons.user,
                size: 26,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Log in to continue',
              textAlign: TextAlign.center,
              style: AppText.heading(
                size: 22,
                weight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Log in to $reason.',
              textAlign: TextAlign.center,
              style: AppText.body(
                size: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onLogin,
                child: const Text('Log in'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onSignup,
                child: const Text('Create an account'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
