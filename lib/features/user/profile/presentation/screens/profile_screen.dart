import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../core/session/session.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/app_surfaces.dart';
import '../../../../../core/widgets/confirm_dialog.dart';
import '../../../../../core/widgets/responsive.dart';
import '../../../../../core/widgets/user_avatar.dart';
import '../../../following/presentation/widgets/following_section.dart';
import '../../../auth/presentation/require_account.dart';
import '../../domain/profile_repository.dart';
import '../../domain/user_profile.dart';
import '../../../../../core/content/app_banners.dart';

/// Profile tab (Figma 55:853).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final ProfileRepository? repository;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  ProfileRepository get _repository =>
      widget.repository ?? Services.instance.profile;

  // `ignore`: a reload started outside a frame (the session changed) can
  // fail before the FutureBuilder is listening; it still shows the error.
  Future<UserProfile> _load() => _repository.loadProfile()..ignore();

  late Future<UserProfile> _profile = _load();

  // A block body: an arrow would hand setState the Future, which asserts.
  void _retry() => setState(() {
    _profile = _load();
  });

  @override
  void initState() {
    super.initState();
    // Name, photo or city changed elsewhere (e.g. located from Home).
    Session.changes.addListener(_onSessionChanged);
    // The Wishlist tile counts the saved hearts (an account only).
    if (!Session.isGuest) Services.instance.wishlist.ensureLoaded().ignore();
  }

  @override
  void dispose() {
    Session.changes.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted && Session.isSignedIn) _retry();
  }

  /// Edit Profile; the header reloads when something was saved.
  Future<void> _editProfile() async {
    final saved = await context.push<bool>(AppRoutes.userEditProfile);
    if (saved == true && mounted) _retry();
  }

  /// A profile page that can change what the header shows (city).
  Future<void> _open(String route) async {
    await context.push(route);
    if (mounted) _retry();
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
    // Browsing without an account: only the way in.
    if (Session.isGuest) return const _GuestProfile();
    return ColoredBox(
      color: AppColors.background,
      child: ResponsiveCenter(
        maxWidth: 840,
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
                _Header(profile: profile, onEdit: _editProfile),
                if (!profile.isComplete)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 2),
                    child: _CompleteProfileBanner(onTap: _editProfile),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    profile.isComplete ? 20 : 14,
                    20,
                    0,
                  ),
                  // Wishlist count follows the hearts live.
                  child: ListenableBuilder(
                    listenable: Services.instance.wishlist,
                    builder: (context, _) {
                      final wishlist = Services.instance.wishlist;
                      return _MetricsRow(
                        profile: profile,
                        wishlistCount: wishlist.isLoaded
                            ? wishlist.count
                            : profile.wishlistCount,
                        onWishlist: () => context.push(AppRoutes.userWishlist),
                        onCoins: () => context.push(AppRoutes.userCoins),
                      );
                    },
                  ),
                ),
                // The stores this customer follows.
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 24, 20, 0),
                  child: FollowingSection(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                  child: Column(
                    children: [
                      SettingsGroup(
                        label: 'Preferences',
                        children: [
                          SettingsTile(
                            icon: AppIcons.mapPin,
                            title: 'My Location',
                            subtitle: 'Live location or a city to explore',
                            onTap: () => _open(AppRoutes.userLocation),
                          ),
                          SettingsTile(
                            icon: AppIcons.bell,
                            title: 'Notifications',
                            subtitle: 'Manage your notification preferences',
                            onTap: () => context.push(
                              AppRoutes.userNotificationSettings,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      SettingsGroup(
                        label: 'Account',
                        children: [
                          SettingsTile(
                            icon: AppIcons.settings,
                            title: 'Account Settings',
                            subtitle: 'Privacy, security and account deletion',
                            onTap: () =>
                                context.push(AppRoutes.userAccountSettings),
                          ),
                          SettingsTile(
                            icon: AppIcons.circleHelp,
                            title: 'Help & Support',
                            subtitle: "We're here for you",
                            onTap: () => context.push(AppRoutes.userHelp),
                          ),
                          SettingsTile(
                            icon: AppIcons.logOut,
                            title: 'Logout',
                            subtitle: "Come back soon. We'll miss you",
                            onTap: _logout,
                            destructive: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      ),
    );
  }
}

/// Profile tab for a guest ("Skip"): what an account adds, Log in /
/// Create account, and the help and legal pages anyone may read.
class _GuestProfile extends StatelessWidget {
  const _GuestProfile();

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.of(context);
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            40,
            20,
            MediaQuery.paddingOf(context).bottom + 24,
          ),
          child: AppCard(
            padding: const EdgeInsets.only(top: 24),
            child: LoginPromptPanel(
              reason:
                  'like posts and reels, follow designers, save your '
                  'favourites and earn coins',
              onLogin: () => leaveGuest(router, AppRoutes.login),
              onSignup: () => leaveGuest(router, AppRoutes.signup),
            ),
          ),
        ),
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
            style: AppText.body(size: 14, color: AppColors.textSecondary),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'Retry',
              style: AppText.body(
                size: 14,
                weight: FontWeight.w600,
                color: AppColors.primary,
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
      color: AppColors.onPrimary.withValues(alpha: 0.63),
    );
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, topInset + 24, 24, 28),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
        color: AppColors.primary,
        image: DecorationImage(
          image: bannerImageProvider(BannerSlot.profileHeader),
          onError: (_, _) {}, // keep the solid green on failure
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            AppColors.primary.withValues(alpha: 0.95),
            BlendMode.srcOver,
          ),
        ),
      ),
      child: Row(
        children: [
          // The whole photo is the "Change photo" button (the camera badge
          // alone was a 26 px target).
          Semantics(
            button: true,
            label: 'Change photo',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onEdit,
              behavior: HitTestBehavior.opaque,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.onPrimary, width: 2),
                    ),
                    child: UserAvatar(
                      url: profile.avatarUrl,
                      name: profile.fullName,
                      size: 80,
                      semanticLabel: profile.fullName,
                    ),
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: ExcludeSemantics(
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.shadow,
                              blurRadius: 2,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: AppIcon(
                            AppIcons.camera,
                            size: 14,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            // Name, "Edit profile" and city are one tap target (over 48 px
            // tall), so the lines can sit close together.
            child: Semantics(
              button: true,
              label: 'Edit profile',
              child: GestureDetector(
                onTap: onEdit,
                behavior: HitTestBehavior.opaque,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      // No name yet (sign-up details skipped): ask for it.
                      profile.fullName.trim().isEmpty
                          ? 'Add your name'
                          : profile.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.heading(
                        size: 24,
                        weight: FontWeight.w700,
                        color: AppColors.surface,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Edit profile', style: subtle),
                        const SizedBox(width: 4),
                        AppIcon(
                          AppIcons.chevronRight,
                          size: 12,
                          color: AppColors.onPrimary.withValues(alpha: 0.63),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        AppIcon(
                          AppIcons.mapPin,
                          size: 14,
                          color: AppColors.onPrimary.withValues(alpha: 0.63),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            [
                              if (profile.city.trim().isNotEmpty)
                                profile.city.trim(),
                              if (profile.country.trim().isNotEmpty)
                                profile.country.trim(),
                            ].join(', '),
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
        color: AppColors.primaryLight,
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
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Get better recommendations and a personalized experience',
            style: AppText.body(
              size: 12,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primary,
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
                      color: AppColors.surface,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const AppIcon(
                    AppIcons.chevronRight,
                    size: 10,
                    color: AppColors.surface,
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
  const _MetricsRow({
    required this.profile,
    required this.wishlistCount,
    required this.onWishlist,
    required this.onCoins,
  });

  final UserProfile profile;
  final int wishlistCount;
  final VoidCallback onWishlist;
  final VoidCallback onCoins;

  @override
  Widget build(BuildContext context) {
    // Same height whatever the values say.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _MetricCard(
              icon: AppIcons.heart,
              value: Formatters.countOrEmpty(
                wishlistCount,
                empty: 'No saved items',
                singular: 'saved item',
                plural: 'saved items',
              ),
              label: 'Wishlist',
              onTap: onWishlist,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: _MetricCard(
              icon: AppIcons.coins,
              value: Formatters.countOrEmpty(
                profile.coinBalance,
                empty: 'Start earning',
                singular: 'coin',
                plural: 'coins',
              ),
              label: 'Coins',
              onTap: onCoins,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.value,
    required this.label,
    this.onTap,
  });

  final String icon;
  final String value;
  final String label;

  /// `null` = not tappable.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      semanticLabel: '$label: $value',
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: AppIcon(icon, size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 11.5,
                    weight: FontWeight.w500,
                    color: AppColors.textSecondary,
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
