import 'package:flutter/material.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/app_features.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../domain/user_account.dart';
import '../widgets/account_widgets.dart';

/// USER: Notification Settings (Figma 788:22455), opened from Profile →
/// Notifications. Every switch saves at once and flips back if the server
/// refuses. With "Allow Notifications" off the others are dimmed but keep
/// their values.
class UserNotificationSettingsScreen extends StatefulWidget {
  const UserNotificationSettingsScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final UserAccountRepository? repository;

  @override
  State<UserNotificationSettingsScreen> createState() =>
      _UserNotificationSettingsScreenState();
}

class _UserNotificationSettingsScreenState
    extends State<UserNotificationSettingsScreen> {
  // Fixed grouping of the page (titles are app copy, values are data).
  static const _groups = [
    (
      'Booking Notifications',
      'Updates about your appointments and bookings.',
      [
        (NotificationSetting.bookingConfirmations, AppIcons.calendarDays),
        (NotificationSetting.appointmentReminders, AppIcons.bell),
        (NotificationSetting.bookingUpdates, AppIcons.clock),
      ],
    ),
    (
      'Designer & New Arrival Updates',
      'Stay updated with your favourite designers and new arrivals.',
      [
        (NotificationSetting.newCollections, AppIcons.star),
        (NotificationSetting.designerUpdates, AppIcons.heart),
      ],
    ),
    (
      'App & Account Notifications',
      'Important updates about your account and app.',
      [
        (NotificationSetting.appUpdates, AppIcons.settings),
        (NotificationSetting.securityAlerts, AppIcons.shieldCheck),
      ],
    ),
  ];

  UserAccountRepository get _repository =>
      widget.repository ?? Services.instance.userAccount;

  NotificationPreferences? _prefs;
  bool _failed = false;

  /// Counts saves so only the latest one may roll back.
  int _saves = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final prefs = await _repository.loadNotifications();
      if (mounted) setState(() => _prefs = prefs);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  /// Optimistic: show [next] now, save, restore on failure.
  Future<void> _apply(NotificationPreferences next) async {
    final before = _prefs;
    final save = ++_saves;
    setState(() => _prefs = next);
    try {
      await _repository.saveNotifications(next);
    } catch (_) {
      if (!mounted || save != _saves) return;
      setState(() => _prefs = before);
      accountToast(context, 'Could not update. Try again.');
    }
  }

  void _toggle(NotificationSetting setting, bool on) {
    final prefs = _prefs!;
    final off = {...prefs.off};
    on ? off.remove(setting) : off.add(setting);
    _apply(prefs.copyWith(off: off));
  }

  @override
  Widget build(BuildContext context) {
    final prefs = _prefs;
    return ListenableBuilder(
      listenable: AppFeatures.instance,
      builder: (context, _) {
        final groups = [
          for (final g in _groups)
            if (AppFeatures.instance.booking || g.$1 != 'Booking Notifications')
              g,
        ];
        return AccountPage(
          children: [
            const AccountTitle(
              title: 'Notification Settings',
              subtitle: 'Choose what notifications you want to receive.',
            ),
            const SizedBox(height: 22),
            if (prefs == null)
              AccountLoad(failed: _failed, onRetry: _load)
            else ...[
              AccountCard(
                color: AppColors.surfaceVariant,
                children: [
                  AccountRow(
                    icon: AppIcons.bell,
                    title: 'Allow Notifications',
                    subtitle: 'Turn on/off all notifications from Flaunze.',
                    headingTitle: true,
                    trailing: AccountSwitch(
                      value: prefs.allowAll,
                      onChanged: (v) => _apply(prefs.copyWith(allowAll: v)),
                      label: 'Allow Notifications',
                    ),
                  ),
                ],
              ),
              for (final (title, subtitle, settings) in groups) ...[
                const SizedBox(height: 20),
                Text(
                  title,
                  style: AppText.heading(
                    size: 16.5,
                    weight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: AppText.body(
                    size: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                AccountCard(
                  children: [
                    for (final (setting, icon) in settings)
                      AccountRow(
                        icon: icon,
                        title: setting.title,
                        subtitle: setting.subtitle,
                        trailing: AccountSwitch(
                          // Shown off while everything is off; the choice is kept.
                          value: prefs.allowAll && prefs.isOn(setting),
                          onChanged: prefs.allowAll
                              ? (v) => _toggle(setting, v)
                              : null,
                          label: setting.title,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ],
        );
      },
    );
  }
}
