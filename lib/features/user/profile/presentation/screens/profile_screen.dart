import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/session/session.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/confirm_dialog.dart';
import '../../data/mock_profile_repository.dart';
import '../../domain/profile_repository.dart';
import '../../domain/user_profile.dart';
import '../../../../../core/content/app_banners.dart';

/// Profile tab (Figma 55:853).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.repository = const MockProfileRepository(),
  });

  final ProfileRepository repository;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<UserProfile> _profile = widget.repository.loadProfile();

  void _retry() => setState(() => _profile = widget.repository.loadProfile());

  void _comingSoon(String what) {
    // TODO(confirm): wire to the real screen once it exists.
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$what is coming soon')));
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
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ColoredBox(
      color: AppColors.pageBg,
      child: FutureBuilder<UserProfile>(
        future: _profile,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) return _ErrorState(onRetry: _retry);
          final profile = snapshot.requireData;
          return SingleChildScrollView(
            padding: EdgeInsets.only(bottom: bottomInset + 8),
            child: Column(
              children: [
                _Header(
                  profile: profile,
                  onEdit: () => _comingSoon('Edit profile'),
                ),
                if (!profile.isComplete)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 2),
                    child: _CompleteProfileBanner(
                      onTap: () => _comingSoon('Complete profile'),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    profile.isComplete ? 20 : 2,
                    24,
                    0,
                  ),
                  child: _MetricsRow(profile: profile),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                  child: Column(
                    children: [
                      _MenuRow(
                        icon: AppIcons.mapPin,
                        title: 'My Addresses',
                        subtitle: 'Manage your delivery addresses',
                        onTap: () => _comingSoon('My Addresses'),
                      ),
                      _MenuRow(
                        icon: AppIcons.circleHelp,
                        title: 'Help & Support',
                        subtitle: "We're here for you",
                        onTap: () => _comingSoon('Help & Support'),
                      ),
                      _MenuRow(
                        icon: AppIcons.gift,
                        title: 'My Gift Cards',
                        subtitle: 'Redeem and add money to your wallet',
                        onTap: () => _comingSoon('Gift cards'),
                      ),
                      _MenuRow(
                        icon: AppIcons.bell,
                        title: 'Notifications',
                        subtitle: 'Manage your notification preferences',
                        onTap: () => _comingSoon('Notifications'),
                      ),
                      _MenuRow(
                        icon: AppIcons.settings,
                        title: 'Account Settings',
                        subtitle: 'Privacy, security and account deletion',
                        onTap: () => _comingSoon('Account settings'),
                      ),
                      _MenuRow(
                        icon: AppIcons.logOut,
                        title: 'Logout',
                        subtitle: "Come back soon. We'll miss you",
                        onTap: _logout,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Could not load your profile.',
            style: AppText.body(size: 14, color: AppColors.textMuted),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'Retry',
              style: AppText.body(
                size: 14,
                weight: FontWeight.w600,
                color: AppColors.profileHeader,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.profile, required this.onEdit});

  final UserProfile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final subtle = AppText.body(
      size: 13,
      weight: FontWeight.w500,
      color: Colors.white.withValues(alpha: 0.63),
    );
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, topInset + 36, 24, 36),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
        color: AppColors.profileHeader,
        image: DecorationImage(
          image: bannerImageProvider(BannerSlot.profileHeader),
          onError: (_, _) {}, // keep the solid green on failure
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            AppColors.profileHeader.withValues(alpha: 0.95),
            BlendMode.srcOver,
          ),
        ),
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: ClipOval(
                  child: AppImage(
                    profile.avatarUrl,
                    width: 80,
                    height: 80,
                    semanticLabel: profile.fullName,
                  ),
                ),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Semantics(
                  button: true,
                  label: 'Change photo',
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.13),
                          blurRadius: 2,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: AppIcon(
                        AppIcons.camera,
                        size: 14,
                        color: AppColors.profileHeader,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.heading(
                    size: 24,
                    weight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: onEdit,
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Edit profile', style: subtle),
                      const SizedBox(width: 4),
                      AppIcon(
                        AppIcons.chevronRight,
                        size: 12,
                        color: Colors.white.withValues(alpha: 0.63),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    AppIcon(
                      AppIcons.mapPin,
                      size: 14,
                      color: Colors.white.withValues(alpha: 0.63),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '${profile.city}, ${profile.country}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: subtle.copyWith(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompleteProfileBanner extends StatelessWidget {
  const _CompleteProfileBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.profileBanner,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Complete your profile',
            style: AppText.heading(
              size: 18,
              weight: FontWeight.w700,
              color: AppColors.profileHeader,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Get better recommendations and a personalized experience',
            style: AppText.body(
              size: 12,
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.profileHeader,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Complete Profile',
                    style: AppText.body(
                      size: 11,
                      weight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const AppIcon(
                    AppIcons.chevronRight,
                    size: 10,
                    color: Colors.white,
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

class _MetricsRow extends StatelessWidget {
  const _MetricsRow({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MetricCard(
            icon: AppIcons.creditCard,
            value: Formatters.rupees(profile.walletBalance),
            label: 'Wallet',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricCard(
            icon: AppIcons.heart,
            value: Formatters.countOrEmpty(
              profile.wishlistCount,
              empty: 'No saved items',
              singular: 'saved item',
              plural: 'saved items',
            ),
            label: 'Wishlist',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricCard(
            icon: AppIcons.calendar,
            value: Formatters.countOrEmpty(
              profile.bookingCount,
              empty: 'No bookings',
              singular: 'booking',
              plural: 'bookings',
            ),
            label: 'Bookings',
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final String icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.metricBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          AppIcon(icon, size: 28, color: AppColors.profileHeader),
          const SizedBox(height: 8),
          Text(
            value,
            textAlign: TextAlign.center,
            style: AppText.body(
              size: 12,
              weight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppText.body(
              size: 13,
              weight: FontWeight.w700,
              color: AppColors.textStrong,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.menuBorder)),
          ),
          child: Row(
            children: [
              AppIcon(icon, size: 22, color: AppColors.profileHeader),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.body(
                        size: 15,
                        weight: FontWeight.w600,
                        color: AppColors.textStrong,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppText.body(size: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              const AppIcon(
                AppIcons.chevronRight,
                size: 16,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
