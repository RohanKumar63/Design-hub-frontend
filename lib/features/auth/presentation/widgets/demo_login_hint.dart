import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/config/api_config.dart';
import '../../../../core/mock/mock_accounts.dart';
import '../../../../core/session/user_role.dart';

/// Mock mode only: shows the test login for [role]; tapping it fills the
/// form, so every tester signs in to the same account. Hidden when the app
/// talks to the real backend.
class DemoLoginHint extends StatelessWidget {
  const DemoLoginHint({super.key, required this.role, required this.onFill});

  final UserRole role;

  /// Receives (email, password).
  final void Function(String email, String password) onFill;

  @override
  Widget build(BuildContext context) {
    if (!ApiConfig.useMockData) return const SizedBox.shrink();
    final account = MockAccounts.forRole(role);
    return Semantics(
      button: true,
      label: 'Use test account',
      child: InkWell(
        onTap: () => onFill(account.email, account.password),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.successBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Text.rich(
            TextSpan(
              text: 'Test account (tap to fill)\n',
              style: AppText.body(
                size: 11,
                weight: FontWeight.w600,
                color: AppColors.primaryDark,
              ),
              children: [
                TextSpan(
                  text: '${account.email}  ·  ${account.password}',
                  style: AppText.body(size: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
