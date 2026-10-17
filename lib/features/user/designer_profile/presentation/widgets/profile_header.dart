import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/soon_badge.dart';
import '../../../../../core/widgets/tap_target.dart';
import '../../domain/designer_profile.dart';

/// Tabs under the profile header. Order = display order.
enum DesignerTab { store, post, reels }

/// Who is looking at a store page. The page is shared; only the tools
/// differ: a customer can follow and book, the owner edits their content.
enum StoreViewer { customer, owner }

/// Height of the full-width storefront banner below the status bar.
const double kStoreBannerHeight = 168;

/// Full-width storefront picture at the top of the page. It runs up under
/// the status bar; [StoreTopButtons] float over it.
class StoreBanner extends StatelessWidget {
  const StoreBanner({super.key, required this.profile});

  final DesignerProfile profile;

  @override
  Widget build(BuildContext context) {
    return AppImage(
      profile.bannerUrl,
      height: MediaQuery.paddingOf(context).top + kStoreBannerHeight,
      width: double.infinity,
      semanticLabel: '${profile.name} storefront',
    );
  }
}

/// White round Back · Share · "…" buttons floating over the banner. Once the
/// banner has scrolled away ([solid]) they sit on a page-coloured bar so the
/// page content does not show through the status bar.
class StoreTopButtons extends StatelessWidget {
  const StoreTopButtons({
    super.key,
    required this.solid,
    required this.onBack,
    required this.onShare,
    this.onMore,
  });

  final bool solid;
  final VoidCallback onBack;
  final VoidCallback onShare;

  /// `null` hides the "…" button (the owner's own store).
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.fromLTRB(12, top + 8, 12, 8),
      decoration: BoxDecoration(
        color: solid ? AppColors.background : Colors.transparent,
        border: Border(
          bottom: BorderSide(
            color: solid ? AppColors.border : Colors.transparent,
          ),
        ),
      ),
      child: Row(
        children: [
          _CircleButton(
            icon: AppIcons.chevronLeft,
            label: 'Back',
            onTap: onBack,
          ),
          const Spacer(),
          _CircleButton(icon: AppIcons.share, label: 'Share', onTap: onShare),
          if (onMore != null) ...[
            const SizedBox(width: 8),
            _CircleButton(
              icon: AppIcons.ellipsis,
              label: 'More options',
              onTap: onMore!,
            ),
          ],
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
          ),
          child: AppIcon(icon, size: 22, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

/// Logo, name + verified, handle, bio, location, Posts / Followers, and
/// Follow (customers) or Edit Profile (owner).
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.profile,
    required this.following,
    required this.onFollow,
    this.onEditProfile,
  });

  final DesignerProfile profile;
  final bool following;
  final VoidCallback onFollow;

  /// Set for the owner: "Edit Profile" replaces Follow.
  final VoidCallback? onEditProfile;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final muted = AppText.body(
      size: 12,
      color: AppColors.textSecondary,
      height: 17 / 12,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DesignerLogo(name: p.name, logoUrl: p.logoUrl, size: 80),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.heading(
                        size: 22,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        height: 28 / 22,
                      ),
                    ),
                  ),
                  if (p.isVerified) ...[
                    const SizedBox(width: 6),
                    SvgPicture.asset(
                      AppIcons.verified,
                      width: 18,
                      height: 18,
                      semanticsLabel: 'Verified',
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (p.handle.isNotEmpty) ...[
                          Text(
                            '@${p.handle}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: muted,
                          ),
                          const SizedBox(height: 4),
                        ],
                        if (p.bio.isNotEmpty) Text(p.bio, style: muted),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _Stats(
                    profile: p,
                    action: onEditProfile != null
                        ? _PillButton(
                            label: 'Edit Profile',
                            icon: AppIcons.pencil,
                            filled: false,
                            onTap: onEditProfile!,
                          )
                        : _PillButton(
                            label: following ? 'Following' : 'Follow',
                            filled: !following,
                            toggled: following,
                            onTap: onFollow,
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  AppIcon(
                    AppIcons.mapPin,
                    size: 15,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '${p.area} · ${Formatters.distanceShort(p.distanceKm)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "24 Posts · 12.5K Followers" with Follow / Edit Profile under them.
class _Stats extends StatelessWidget {
  const _Stats({required this.profile, required this.action});

  final DesignerProfile profile;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    Widget stat(int value, String label) => Column(
      children: [
        Text(
          Formatters.compactCount(value),
          style: AppText.heading(
            size: 18,
            weight: FontWeight.w600,
            color: AppColors.textPrimary,
            height: 22 / 18,
          ),
        ),
        Text(
          label,
          style: AppText.body(size: 11, color: AppColors.textSecondary),
        ),
      ],
    );
    return IntrinsicWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              stat(
                profile.postCount,
                profile.postCount == 1 ? 'Post' : 'Posts',
              ),
              const SizedBox(width: 16),
              stat(profile.followerCount, 'Followers'),
            ],
          ),
          const SizedBox(height: 8),
          action,
        ],
      ),
    );
  }
}

/// Small rounded Follow / Following / Edit Profile button (48 px tap area).
class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.filled,
    required this.onTap,
    this.icon,
    this.toggled,
  });

  final String label;
  final bool filled;
  final VoidCallback onTap;
  final String? icon;

  /// Follow state for screen readers; `null` for plain buttons.
  final bool? toggled;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? AppColors.onPrimary : AppColors.primary;
    return Semantics(
      button: true,
      toggled: toggled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        // 34 px pill inside a 48 px tap area, as wide as the stats above.
        child: SizedBox(
          height: kMinTapTarget,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 7),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: filled ? AppColors.primary : AppColors.surface,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: AppColors.primary),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  AppIcon(icon!, size: 13, color: fg),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: AppText.body(
                    size: 12,
                    weight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round brand logo, or a gold monogram built from the name. Designed at 64;
/// other [size]s scale the monogram text with it.
class DesignerLogo extends StatelessWidget {
  const DesignerLogo({
    super.key,
    required this.name,
    this.logoUrl,
    this.size = 64,
  });

  final String name;
  final String? logoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = logoUrl;
    if (url != null && url.isNotEmpty) {
      return ClipOval(
        child: AppImage(
          url,
          width: size,
          height: size,
          semanticLabel: '$name logo',
        ),
      );
    }
    final words = name.trim().split(RegExp(r'\s+'));
    final first = words.first.toUpperCase();
    final rest = words.skip(1).join(' ').toUpperCase();
    final k = size / 64;
    TextStyle gold(double fontSize, double height, [double spacing = 0]) =>
        AppText.heading(
          size: fontSize * k,
          // Light gold on the dark green circle (logo monogram).
          color: AppColors.secondaryFill,
          height: height / fontSize,
        ).copyWith(letterSpacing: spacing * k);
    return Semantics(
      image: true,
      label: '$name logo',
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(first.isEmpty ? '' : first[0], style: gold(28, 28)),
              Text(first, style: gold(8, 10, 1.6)),
              if (rest.isNotEmpty) Text(rest, style: gold(5, 7, 1.2)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Store · Posts · Reels tab strip with icons; the current tab is tinted.
class ProfileTabs extends StatelessWidget {
  const ProfileTabs({super.key, required this.current, required this.onTap});

  final DesignerTab current;
  final ValueChanged<DesignerTab> onTap;

  static String label(DesignerTab tab) => switch (tab) {
    DesignerTab.store => 'Store',
    DesignerTab.post => 'Posts',
    DesignerTab.reels => 'Reels',
  };

  static String icon(DesignerTab tab) => switch (tab) {
    DesignerTab.store => AppIcons.store,
    DesignerTab.post => AppIcons.layoutGrid,
    DesignerTab.reels => AppIcons.circlePlay,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          for (final tab in DesignerTab.values)
            Expanded(
              child: _Tab(tab: tab, selected: tab == current, onTap: onTap),
            ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.tab, required this.selected, required this.onTap});

  final DesignerTab tab;
  final bool selected;
  final ValueChanged<DesignerTab> onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: ProfileTabs.label(tab),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => onTap(tab),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 52,
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryLight : Colors.transparent,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            border: Border(
              bottom: BorderSide(
                color: selected ? AppColors.primary : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(ProfileTabs.icon(tab), size: 20, color: color),
                const SizedBox(width: 8),
                Text(
                  ProfileTabs.label(tab),
                  style: AppText.body(
                    size: 14,
                    weight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sticky bottom actions. Store tab: Get Directions + Book Appointment;
/// other tabs: one wide Book Appointment button.
class ProfileFooter extends StatelessWidget {
  const ProfileFooter({
    super.key,
    required this.withDirections,
    required this.onDirections,
    required this.onBook,
  });

  final bool withDirections;
  final VoidCallback onDirections;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 12),
        child: withDirections
            ? Row(
                children: [
                  Expanded(
                    flex: 9,
                    child: _DirectionsButton(onTap: onDirections),
                  ),
                  const SizedBox(width: 12),
                  Expanded(flex: 11, child: _BookButton(onTap: onBook)),
                ],
              )
            : _BookButton(onTap: onBook),
      ),
    );
  }
}

class _DirectionsButton extends StatelessWidget {
  const _DirectionsButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(
                  AppIcons.navigation,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Get Directions',
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 6),
                const SoonBadge(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BookButton extends StatelessWidget {
  const _BookButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 52,
          width: double.infinity,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(
                  AppIcons.calendar,
                  size: 20,
                  color: AppColors.onPrimary,
                ),
                const SizedBox(width: 10),
                Text(
                  'Book Appointment',
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w600,
                    color: AppColors.onPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
