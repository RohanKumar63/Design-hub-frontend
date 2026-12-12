import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_decor.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/app_features.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../domain/account_settings.dart';
import '../widgets/settings_widgets.dart';

/// DESIGNER: notification channels, types and quiet hours (Figma 124:640).
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final AccountSettingsRepository? repository;

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  AccountSettingsRepository get _repository =>
      widget.repository ?? Services.instance.accountSettings;

  NotificationSettings? _settings;
  bool _loading = true;
  bool _failed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final s = await _repository.loadNotificationSettings();
      if (!mounted) return;
      setState(() {
        _settings = s;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  void _update(NotificationSettings next) => setState(() => _settings = next);

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pickTime({required bool from}) async {
    final s = _settings!;
    final minutes = from ? s.quietFromMinutes : s.quietToMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    if (picked == null || !mounted) return;
    final value = picked.hour * 60 + picked.minute;
    _update(
      from
          ? s.copyWith(quietFromMinutes: value)
          : s.copyWith(quietToMinutes: value),
    );
  }

  Future<void> _save() async {
    final s = _settings;
    if (s == null || _saving) return;
    if (s.quietHoursEnabled && s.quietFromMinutes == s.quietToMinutes) {
      _snack('Quiet hours need a different start and end time.');
      return;
    }
    setState(() => _saving = true);
    try {
      final saved = await _repository.saveNotificationSettings(s);
      if (!mounted) return;
      setState(() => _settings = saved);
      _snack('Settings saved');
    } catch (e) {
      if (mounted) {
        _snack(
          e is AccountException ? e.message : 'Could not save. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _settings;
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SettingsHeader(
              onBack: () =>
                  popOr(context, () => context.go(AppRoutes.designerAccount)),
              color: AppColors.primary,
              showLogo: true,
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  designerNavClearance(context),
                ),
                children: [
                  const SettingsTitle(
                    title: 'Notification Settings',
                    subtitle:
                        'Stay updated with important updates and never miss '
                        'an opportunity.',
                    titleColor: AppColors.primary,
                    subtitleColor: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 24),
                  const _Banner(),
                  const SizedBox(height: 24),
                  if (_loading)
                    const DesignerLoading(color: AppColors.primary)
                  else if (_failed || s == null)
                    DesignerMessage(
                      text: 'Could not load your settings.',
                      actionLabel: 'Retry',
                      onAction: _load,
                      color: AppColors.primary,
                    )
                  else ...[
                    const _SectionHeader(
                      title: 'Notification Channels',
                      subtitle: 'Select how you want to receive notifications.',
                    ),
                    const SizedBox(height: 8),
                    _Group(
                      rows: [
                        _ToggleRow(
                          icon: AppIcons.bell,
                          title: 'Push Notifications',
                          subtitle: 'Receive notifications on your device.',
                          value: s.push,
                          onChanged: (v) => _update(s.copyWith(push: v)),
                        ),
                        _ToggleRow(
                          icon: AppIcons.mail,
                          title: 'Email Notifications',
                          subtitle: 'Receive notifications via email.',
                          value: s.email,
                          onChanged: (v) => _update(s.copyWith(email: v)),
                        ),
                        _ToggleRow(
                          icon: AppIcons.messageSquare,
                          title: 'SMS Notifications',
                          subtitle: 'Receive important updates via SMS.',
                          value: s.sms,
                          onChanged: (v) => _update(s.copyWith(sms: v)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const _SectionHeader(
                      title: 'Notification Preferences',
                      subtitle: 'Choose the types of notifications you want to receive.',
                    ),
                    const SizedBox(height: 8),
                    ListenableBuilder(
                      listenable: AppFeatures.instance,
                      builder: (context, _) => _Group(
                        rows: [
                          if (AppFeatures.instance.booking)
                            _ToggleRow(
                              icon: AppIcons.circleCheck,
                              title: 'Booking Confirmations',
                              subtitle:
                                  'Get notified when a client confirms a booking.',
                              value: s.bookingConfirmations,
                              onChanged: (v) =>
                                  _update(s.copyWith(bookingConfirmations: v)),
                            ),
                          _ToggleRow(
                            icon: AppIcons.star,
                            title: 'Reviews & Ratings',
                            subtitle:
                                'Get notified when you receive a new review or rating.',
                            value: s.reviews,
                            onChanged: (v) => _update(s.copyWith(reviews: v)),
                          ),
                          _ToggleRow(
                            icon: AppIcons.megaphone,
                            title: 'Promotions & Updates',
                            subtitle:
                                'Receive updates about new features, offers and '
                                'platform news.',
                            value: s.promotions,
                            onChanged: (v) =>
                                _update(s.copyWith(promotions: v)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _QuietHours(
                      settings: s,
                      onToggle: (v) =>
                          _update(s.copyWith(quietHoursEnabled: v)),
                      onPickFrom: () => _pickTime(from: true),
                      onPickTo: () => _pickTime(from: false),
                    ),
                    const SizedBox(height: 24),
                    SettingsButton(
                      label: 'Save Settings',
                      color: AppColors.primary,
                      height: 52,
                      loading: _saving,
                      onPressed: _save,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner();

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
          const IconDot(
            icon: AppIcons.bell,
            size: 36,
            iconSize: 18,
            background: AppColors.surface,
            color: AppColors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Manage Notifications',
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Choose what you want to be notified about and how you want '
                  'to receive notifications.',
                  style: AppText.body(
                    size: 11,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppText.heading(
            size: 16,
            weight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: AppText.body(size: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

/// White rounded card with dividers between rows.
class _Group extends StatelessWidget {
  const _Group({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppDecor.cardShadows,
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: AppColors.divider),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  final String icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            IconDot(
              icon: icon,
              size: 32,
              iconSize: 16,
              background: AppColors.primaryLight,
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
                      size: 14,
                      weight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppText.body(
                      size: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SettingsSwitch(value: value, onChanged: onChanged, label: title),
          ],
        ),
      ),
    );
  }
}

class _QuietHours extends StatelessWidget {
  const _QuietHours({
    required this.settings,
    required this.onToggle,
    required this.onPickFrom,
    required this.onPickTo,
  });

  final NotificationSettings settings;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPickFrom;
  final VoidCallback onPickTo;

  @override
  Widget build(BuildContext context) {
    final on = settings.quietHoursEnabled;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppDecor.cardShadows,
      ),
      child: Column(
        children: [
          _ToggleRow(
            icon: AppIcons.moon,
            title: 'Quiet Hours',
            subtitle:
                'Pause non-important notifications during specific hours.',
            value: on,
            onChanged: onToggle,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            // Times stay visible but inactive while quiet hours are off.
            child: Opacity(
              opacity: on ? 1 : 0.5,
              child: Row(
                children: [
                  Expanded(
                    child: _TimeField(
                      label: 'From',
                      minutes: settings.quietFromMinutes,
                      onTap: on ? onPickFrom : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TimeField(
                      label: 'To',
                      minutes: settings.quietToMinutes,
                      onTap: on ? onPickTo : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.label,
    required this.minutes,
    required this.onTap,
  });

  final String label;
  final int minutes;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: AppText.body(size: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            button: true,
            label: '$label time',
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const AppIcon(
                      AppIcons.clock,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        Formatters.minutesOfDay(minutes),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 12,
                          weight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const AppIcon(
                      AppIcons.chevronDown,
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
