import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/config/api_config.dart';
import '../../../../core/mock/mock_accounts.dart';
import '../../../../core/session/user_role.dart';
import '../../data/mock_auth_repository.dart';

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

/// Mock mode only: the sign-up code box. The mock never sends a real email,
/// so tapping fills a code it accepts ([MockAuthRepository.testCode]; any
/// 6 digits except 000000 also work). Hidden with the real backend.
class DemoOtpHint extends StatelessWidget {
  const DemoOtpHint({super.key, required this.onFill});

  final ValueChanged<String> onFill;

  @override
  Widget build(BuildContext context) {
    if (!ApiConfig.useMockData) return const SizedBox.shrink();
    const code = MockAuthRepository.testCode;
    return Semantics(
      button: true,
      label: 'Use test code',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onFill(code),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.successBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Text.rich(
            TextSpan(
              text: 'Test mode: no email is sent (tap to fill)\n',
              style: AppText.body(
                size: 11,
                weight: FontWeight.w600,
                color: AppColors.primaryDark,
              ),
              children: [
                TextSpan(
                  text: 'Code $code  ·  any 6 digits except 000000 work',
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
