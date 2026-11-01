import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/widgets/tap_target.dart';
import '../../../../../core/widgets/hide_on_scroll.dart';
import '../../../../../app/di/services.dart';
import '../../../../../core/widgets/confirm_dialog.dart';
import '../../../../../core/session/session.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/app_features.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../domain/designer_profile.dart';
import '../../domain/designer_profile_repository.dart';
import '../widgets/social_icon.dart';

/// One row of the settings list.
class _MenuItem {
  const _MenuItem(
    this.icon,
    this.title,
    this.subtitle, {
    this.destructive = false,
    this.route,
    this.isLogout = false,
  });

  final String icon;
  final String title;
  final String subtitle;
  final bool destructive;

  /// Page this row opens (`null` only for Log Out).
  final String? route;

  /// Signs out instead of opening a page.
  final bool isLogout;

  /// Availability and Booking Calendar: only while booking is on.
  bool get needsBooking =>
      route == AppRoutes.designerAvailability ||
      route == AppRoutes.designerProfileCalendar;
}

// Fixed navigation entries of the app, not backend data.
const _menu = [
  _MenuItem(
    AppIcons.mapPin,
    'Store Location',
    'Your studio address and map pin for directions',
    route: AppRoutes.designerStoreLocation,
  ),
  _MenuItem(
    AppIcons.fileText,
    'About Me',
    'Tell clients about your experience and expertise',
    route: AppRoutes.designerAbout,
  ),
  _MenuItem(
    AppIcons.toolbox,
    'Skills & Specializations',
    'Add your skills and areas of expertise',
    route: AppRoutes.designerSkills,
  ),
  _MenuItem(
    AppIcons.clock,
    'Availability',
    'Set your working hours and availability',
    route: AppRoutes.designerAvailability,
  ),
  _MenuItem(
    AppIcons.calendar,
    'Booking Calendar',
    'See your appointments and free slots',
    route: AppRoutes.designerProfileCalendar,
  ),
  _MenuItem(
    AppIcons.lock,
    'Change Password',
    'Update your account password',
    route: AppRoutes.designerChangePassword,
  ),
  _MenuItem(
    AppIcons.bell,
    'Notification Settings',
    'Manage your notification preferences',
    route: AppRoutes.designerNotificationSettings,
  ),
  _MenuItem(
    AppIcons.lifeBuoy,
    'Help & Support',
    'Get answers or reach out to our team',
    route: AppRoutes.designerSupport,
  ),
  _MenuItem(
    AppIcons.trash2,
    'Delete Account',
    'Permanently delete your account',
    destructive: true,
    route: AppRoutes.designerDeleteAccount,
  ),
  _MenuItem(
    AppIcons.logOut,
    'Log Out',
    'Sign out of your designer account',
    isLogout: true,
  ),
];

/// DESIGNER profile tab: profile card and account settings (Figma 104:4).
class MyProfileScreen extends StatefulWidget {
  const MyProfileScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerProfileRepository? repository;

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen> {
  DesignerProfileRepository get _repository =>
      widget.repository ?? Services.instance.designerProfile;

  DesignerProfile? _profile;
  bool _loading = true;
  bool _failed = false;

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
      final p = await _repository.loadProfile();
      if (!mounted) return;
      setState(() {
        _profile = p;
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

  Future<void> _edit() async {
    await context.push(AppRoutes.designerProfileEdit);
    if (mounted) _load();
  }

  Future<void> _logout() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Log out?',
      message: 'You can log back in any time.',
      confirmLabel: 'Log out',
      cancelLabel: 'Stay',
      destructive: true,
    );
    if (!ok || !mounted) return;
    // TODO(backend): also revoke the token on the server.
    Session.signOut();
    context.go(AppRoutes.designerLogin);
  }

  void _open(_MenuItem item) {
    if (item.isLogout) {
      _logout();
    } else if (item.route != null) {
      context.push(item.route!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            HideOnScrollHeader(
              child: DesignerTopBar(
                leading: DesignerBackLink(
                  onTap: () => context.go(AppRoutes.designerHome),
                  color: AppColors.primary,
                ),
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 4),
                avatarSize: 32,
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    24,
                    8,
                    24,
                    designerNavClearance(context),
                  ),
                  children: [
                    _Hero(
                      onViewStore: () => context.push(AppRoutes.designerStore),
                    ),
                    const SizedBox(height: 8),
                    if (_loading && _profile == null)
                      const DesignerLoading(color: AppColors.primary)
                    else if (_failed && _profile == null)
                      DesignerMessage(
                        text: 'Could not load your profile.',
                        actionLabel: 'Retry',
                        onAction: _load,
                        color: AppColors.primary,
                      )
                    else ...[
                      _ProfileCard(profile: _profile!, onEdit: _edit),
                      const SizedBox(height: 10),
                      for (final item in _menu)
                        if (!item.needsBooking ||
                            AppFeatures.instance.booking) ...[
                          _MenuRow(item: item, onTap: () => _open(item)),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onViewStore});

  final VoidCallback onViewStore;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Profile',
                style: AppText.heading(
                  size: 26,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Manage your profile, preferences and account settings.',
                style: AppText.body(size: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _Pill(
          label: 'View Store',
          icon: AppIcons.externalLink,
          iconAfter: true,
          filled: true,
          onTap: onViewStore,
        ),
      ],
    );
  }
}

/// Small rounded button used for View Store / Edit Profile / Edit Links.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.icon,
    required this.onTap,
    this.iconAfter = false,
    this.filled = false,
  });

  final String label;
  final String icon;
  final VoidCallback onTap;
  final bool iconAfter;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      style: AppText.body(
        size: 12,
        weight: FontWeight.w600,
        color: AppColors.primary,
      ),
    );
    final glyph = AppIcon(icon, size: 12, color: AppColors.primary);
    // The touch area is 48 px tall; the pill itself keeps its size.
    return InkWell(
      onTap: onTap,
      customBorder: const StadiumBorder(),
      child: MinTapArea(
        minWidth: 0,
        child: Ink(
          decoration: ShapeDecoration(
            color: filled ? AppColors.surface : Colors.transparent,
            shape: const StadiumBorder(
              side: BorderSide(color: AppColors.border),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: filled ? 10 : 12,
              vertical: 6,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: iconAfter
                  ? [text, const SizedBox(width: 4), glyph]
                  : [glyph, SizedBox(width: filled ? 4 : 6), text],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.profile, required this.onEdit});

  final DesignerProfile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final linked = [
      for (final n in SocialNetwork.values)
        if (p.socialLinks[n]?.isNotEmpty ?? false) n,
    ];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Edit Profile floats in the corner, over the card padding.
          Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _Avatar(url: p.avatarUrl, name: p.fullName, onTap: onEdit),
                  const SizedBox(width: 16),
                  Expanded(child: _Details(profile: p)),
                ],
              ),
              // Same spot as before: the pill sits in a 48 px touch area.
              Positioned(
                top: -14,
                right: -5,
                child: _Pill(
                  label: 'Edit Profile',
                  icon: AppIcons.pencil,
                  onTap: onEdit,
                ),
              ),
            ],
          ),
          if (p.bio.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              p.bio,
              style: AppText.body(
                size: 12,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    for (final n in linked)
                      SocialBadge(
                        network: n,
                        size: 28,
                        iconSize: 14,
                        tintAlpha: 0.07,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _Pill(label: 'Edit Links', icon: AppIcons.link, onTap: onEdit),
            ],
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.url, required this.name, required this.onTap});

  final String? url;
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The whole photo is the "Change photo" button (the camera badge alone
    // was a 22 px target).
    return Semantics(
      button: true,
      label: 'Change photo',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 78,
          height: 78,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ClipOval(
                child: AppImage(
                  url,
                  width: 78,
                  height: 78,
                  semanticLabel: name,
                ),
              ),
              Positioned(
                right: -2,
                bottom: 2,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.onPrimary, width: 1.5),
                  ),
                  child: const Center(
                    child: AppIcon(
                      AppIcons.camera,
                      size: 11,
                      color: AppColors.surface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.profile});

  final DesignerProfile profile;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final small = AppText.body(size: 11, color: AppColors.textSecondary);
    Widget line(String icon, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          AppIcon(icon, size: 11, color: AppColors.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: small,
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Starts below the Edit Profile pill in the corner, so a long name
        // gets the full width instead of running under it.
        Padding(
          padding: const EdgeInsets.only(top: 30),
          child: Text(
            p.fullName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.heading(
              size: 18,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(height: 4),
        if (p.isVerified) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.successBg,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppIcon(
                  AppIcons.check,
                  size: 8,
                  color: AppColors.success,
                ),
                const SizedBox(width: 3),
                Text(
                  'VERIFIED',
                  style: AppText.body(
                    size: 10,
                    weight: FontWeight.w700,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
        ],
        Text(
          p.profession,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body(
            size: 13,
            weight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        if (p.location.isNotEmpty) line(AppIcons.mapPin, p.location),
        if (p.email.isNotEmpty) line(AppIcons.mail, p.email),
        if (p.phone.isNotEmpty) line(AppIcons.phone, p.phone),
        if (p.assistantPhone.isNotEmpty)
          line(AppIcons.headset, 'Assistant: ${p.assistantPhone}'),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.item, required this.onTap});

  final _MenuItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = item.destructive;
    return Material(
      color: d ? AppColors.errorBg : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: d ? AppColors.border : AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 34,
                decoration: BoxDecoration(
                  color: d ? AppColors.surface : AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: AppIcon(
                    item.icon,
                    size: 18,
                    color: d ? AppColors.error : AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.title,
                            style: AppText.body(
                              size: 14,
                              weight: FontWeight.w600,
                              color: d
                                  ? AppColors.error
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      style: AppText.body(
                        size: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppIcon(
                AppIcons.chevronRight,
                size: 16,
                color: d ? AppColors.error : AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
