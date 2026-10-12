import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../constants/app_icons.dart';
import '../session/session.dart';
import '../session/user_role.dart';
import 'app_button.dart';
import 'app_icon.dart';

/// Shown for a link that leads nowhere (an old or mistyped address), in
/// place of go_router's bare error page.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  /// The signed-in side's home, or the welcome page.
  static String get _home => switch (Session.user?.role) {
    UserRole.designer => AppRoutes.designerHome,
    UserRole.user => AppRoutes.home,
    null => AppRoutes.welcome,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE9EEE9),
                    shape: BoxShape.circle,
                  ),
                  child: const AppIcon(
                    AppIcons.search,
                    size: 30,
                    color: AppColors.tealDeep,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Page not found',
                  textAlign: TextAlign.center,
                  style: AppText.heading(
                    size: 26,
                    weight: FontWeight.w700,
                    color: AppColors.tealDeep,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'This page has moved or no longer exists.',
                  textAlign: TextAlign.center,
                  style: AppText.body(
                    size: 14,
                    color: AppColors.taupe,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 28),
                AppButton(
                  label: Session.isSignedIn ? 'Back to Home' : 'Go to Welcome',
                  onPressed: () => context.go(_home),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
