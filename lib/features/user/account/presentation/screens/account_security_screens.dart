import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../domain/user_account.dart';

UserAccountRepository get _repo => Services.instance.userAccount;

/// Account Settings → Login Activity: devices signed in to the
/// account; sign one or all others out. Shared by Customers and Designers.
class LoginActivityScreen extends StatefulWidget {
  const LoginActivityScreen({super.key, this.inDesignerShell = false});

  final bool inDesignerShell;

  @override
  State<LoginActivityScreen> createState() => _LoginActivityScreenState();
}

class _LoginActivityScreenState extends State<LoginActivityScreen> {
  late Future<List<LoginSession>> _sessions = _repo.loadSessions();
  bool _busy = false;

  Future<void> _update(Future<List<LoginSession>> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final list = await action();
      if (!mounted) return;
      setState(() => _sessions = Future.value(list));
      showPageToast(context, 'Signed out.');
    } on AccountException catch (e) {
      if (!mounted) return;
      showPageToast(context, e.message);
      setState(() => _sessions = _repo.loadSessions());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Login Activity',
      inDesignerShell: widget.inDesignerShell,
      subtitle:
          'Devices signed in to your account. Sign out any you do not '
          'recognise.',
      children: [
        AsyncView<List<LoginSession>>(
          future: _sessions,
          onRetry: () => setState(() => _sessions = _repo.loadSessions()),
          builder: (context, list) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (list.isEmpty)
                PageCard(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'No active sessions found.',
                    style: AppText.body(
                      size: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              for (final s in list)
                PageCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: InfoRow(
                    icon: s.isPhone ? AppIcons.smartphone : AppIcons.monitor,
                    title: s.device,
                    detail: s.isCurrent
                        ? '${s.place} · Active now'
                        : '${s.place} · ${Formatters.timeAgo(s.lastActive)}',
                    trailing: s.isCurrent
                        ? Text(
                            'This device',
                            style: AppText.body(
                              size: 11,
                              weight: FontWeight.w600,
                              color: AppColors.success,
                            ),
                          )
                        : TextButton(
                            onPressed: _busy
                                ? null
                                : () =>
                                      _update(() => _repo.signOutSession(s.id)),
                            child: const Text('Sign out'),
                          ),
                  ),
                ),
              const SizedBox(height: 8),
              if (list.any((s) => !s.isCurrent))
                PageButton(
                  label: 'Sign out of all other devices',
                  outlined: true,
                  danger: true,
                  busy: _busy,
                  onPressed: () => _update(_repo.signOutOtherSessions),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// USER: Account Settings → Data & Privacy: what the app may do with your
/// data, a copy of your data, and the privacy policy.
class DataPrivacyScreen extends StatefulWidget {
  const DataPrivacyScreen({super.key});

  @override
  State<DataPrivacyScreen> createState() => _DataPrivacyScreenState();
}

class _DataPrivacyScreenState extends State<DataPrivacyScreen> {
  late Future<PrivacySettings> _settings = _repo.loadPrivacy();
  PrivacySettings? _current;

  Future<void> _set(PrivacySettings next) async {
    final before = _current;
    setState(() => _current = next);
    try {
      await _repo.savePrivacy(next);
    } on AccountException catch (e) {
      if (!mounted) return;
      setState(() => _current = before);
      showPageToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Data & Privacy',
      subtitle: 'Choose how your data is used. You can change this any time.',
      children: [
        AsyncView<PrivacySettings>(
          future: _settings,
          onRetry: () => setState(() => _settings = _repo.loadPrivacy()),
          builder: (context, loaded) {
            final s = _current ??= loaded;
            Widget toggle(
              String title,
              String detail,
              bool value,
              PrivacySettings Function(bool v) next,
            ) => PageCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: value,
                onChanged: (v) => _set(next(v)),
                title: Text(
                  title,
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  detail,
                  style: AppText.body(size: 12, color: AppColors.textSecondary),
                ),
              ),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                toggle(
                  'Personalised recommendations',
                  'Suggest designers based on what you view and book.',
                  s.personalizedRecommendations,
                  (v) => s.copyWith(personalizedRecommendations: v),
                ),
                toggle(
                  'Share usage data',
                  'Help improve Flaunze with anonymous usage statistics.',
                  s.shareUsageData,
                  (v) => s.copyWith(shareUsageData: v),
                ),
                toggle(
                  'Show my profile to designers',
                  'Designers you book can see your name and photo.',
                  s.showProfileToDesigners,
                  (v) => s.copyWith(showProfileToDesigners: v),
                ),
                const PageSection('Your data'),
                PageCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(
                    children: [
                      InfoRow(
                        icon: AppIcons.fileText,
                        title: 'Privacy Policy',
                        detail: 'How Flaunze collects and uses data.',
                        onTap: () => context.push(AppRoutes.legal('privacy')),
                      ),
                      const Divider(),
                      InfoRow(
                        icon: AppIcons.fileText,
                        title: 'Terms & Conditions',
                        onTap: () => context.push(AppRoutes.legal('terms')),
                      ),
                      const Divider(),
                      InfoRow(
                        icon: AppIcons.flag,
                        title: 'Submitted Reports',
                        detail: 'Review posts and reels you have reported.',
                        onTap: () => context.push(AppRoutes.userReports),
                      ),
                      const Divider(),
                      InfoRow(
                        icon: AppIcons.userX,
                        title: 'Blocked Stores',
                        detail: 'Manage stores you have blocked.',
                        onTap: () => context.push(AppRoutes.userBlockedStores),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
