import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_decor.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/designer_profile.dart';

/// Tabs under the profile header. Order = display order.
enum DesignerTab { store, post, reels }

/// Who is looking at a store page. The page is shared; only the tools
/// differ: a customer can follow and book, the owner edits their content.
enum StoreViewer { customer, owner }

/// Height of the full-width storefront banner below the status bar.
const double kStoreBannerHeight = 200;

/// Full-width storefront picture at the top of the page.
class StoreBanner extends StatelessWidget {
  const StoreBanner({super.key, required this.profile});

  final DesignerProfile profile;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final top = MediaQuery.paddingOf(context).top;
    final isCustomBanner =
        p.bannerUrl != null && p.bannerUrl!.contains('aarna_store_banner');

    return SizedBox(
      height: top + kStoreBannerHeight,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: AppImage(
              p.bannerUrl,
              semanticLabel: '${p.name} storefront',
              fit: BoxFit.cover,
            ),
          ),
          if (!isCustomBanner) ...[
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.photoScrim, Colors.transparent],
                  stops: [0.25, 0.75],
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: MediaQuery.sizeOf(context).width * 0.4,
              bottom: 52,
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        p.name.toUpperCase(),
                        maxLines: 1,
                        style: AppText.heading(
                          size: 22,
                          weight: FontWeight.w600,
                          color: AppColors.onPrimary,
                          height: 1.1,
                        ).copyWith(letterSpacing: 1.6),
                      ),
                    ),
                    if (p.tagline.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        p.tagline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 11,
                          weight: FontWeight.w500,
                          color: AppColors.onScrimMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// White round Back · Share · "…" buttons floating over the banner.
class StoreTopButtons extends StatelessWidget {
  const StoreTopButtons({
    super.key,
    required this.solid,
    required this.onBack,
    required this.onShare,
    this.onMore,
    this.title,
    this.area,
  });

  final bool solid;

  /// Store name and locality, centred in the bar once it is [solid]
  /// ("Aarna Couture" over "INDIRANAGAR • BANGALORE").
  final String? title;
  final String? area;

  /// "Indiranagar, Bangalore" → "INDIRANAGAR • BANGALORE".
  static String areaCaps(String area) => area
      .split(',')
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .join(' • ')
      .toUpperCase();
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
          Expanded(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 180),
              opacity: solid && (title?.isNotEmpty ?? false) ? 1 : 0,
              child: ExcludeSemantics(
                excluding: !solid,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppText.heading(
                          size: 17,
                          weight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      if (area case final a? when a.isNotEmpty)
                        Text(
                          areaCaps(a),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppText.body(
                            size: 10,
                            weight: FontWeight.w600,
                            color: AppColors.secondary,
                          ).copyWith(letterSpacing: 1.2),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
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
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: AppIcon(icon, size: 20, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

/// Logo, name + verified, handle, bio, and full-width Follow button.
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

    final actionButton = onEditProfile != null
        ? _PillButton(
            label: 'Edit Profile',
            icon: AppIcons.pencil,
            filled: true,
            onTap: onEditProfile!,
          )
        : _PillButton(
            label: following ? 'Following' : 'Follow',
            filled: !following,
            toggled: following,
            onTap: onFollow,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Circular logo overlapping the banner
            SizedBox(
              width: 90,
              height: 48,
              child: OverflowBox(
                alignment: Alignment.bottomCenter,
                maxHeight: 90,
                maxWidth: 90,
                child: Container(
                  padding: const EdgeInsets.all(3.5),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.shadow,
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: DesignerLogo(
                    name: p.name,
                    logoUrl: p.logoUrl,
                    size: 83,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  p.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.heading(
                                    size: 19,
                                    weight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              if (p.isVerified) ...[
                                const SizedBox(width: 5),
                                SvgPicture.asset(
                                  AppIcons.verified,
                                  width: 17,
                                  height: 17,
                                  semanticsLabel: 'Verified',
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          if (p.handle.isNotEmpty)
                            Text(
                              '@${p.handle}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                size: 12,
                                weight: FontWeight.w500,
                                color: AppColors.textBody,
                              ),
                            ),
                          if (p.bio.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              p.bio,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                size: 11.5,
                                weight: FontWeight.w400,
                                color: AppColors.textSecondary,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _HeaderStats(profile: p),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: actionButton),
      ],
    );
  }
}

/// "24 Posts | 12.5K Followers" with subtle vertical divider.
class _HeaderStats extends StatelessWidget {
  const _HeaderStats({required this.profile});

  final DesignerProfile profile;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              Formatters.compactCount(profile.postCount),
              style: AppText.body(
                size: 14,
                weight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              profile.postCount == 1 ? 'Post' : 'Posts',
              style: AppText.body(
                size: 10,
                weight: FontWeight.w400,
                color: AppColors.textSecondary,
                height: 1.1,
              ),
            ),
          ],
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: 1,
          height: 22,
          color: AppColors.border,
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              Formatters.compactCount(profile.followerCount),
              style: AppText.body(
                size: 14,
                weight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Followers',
              style: AppText.body(
                size: 10,
                weight: FontWeight.w400,
                color: AppColors.textSecondary,
                height: 1.1,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Solid dark teal full-width button matching design screenshot.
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
    const teal = AppColors.primary;
    final isFollowing = toggled == true;
    final bg = isFollowing ? AppColors.surface : teal;
    final fg = isFollowing ? teal : AppColors.onPrimary;
    final border = isFollowing ? Border.all(color: teal, width: 1.2) : null;

    return Semantics(
      button: true,
      toggled: toggled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: border,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                AppIcon(icon!, size: 14, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: AppText.body(
                  size: 14,
                  weight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Round brand logo with gold monogram built from name.
class DesignerLogo extends StatelessWidget {
  const DesignerLogo({
    super.key,
    required this.name,
    this.logoUrl,
    this.size = 84,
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
          fit: BoxFit.cover,
        ),
      );
    }
    final words = name.trim().split(RegExp(r'\s+'));
    final first = words.first.toUpperCase();
    final rest = words.skip(1).join(' ').toUpperCase();
    final k = size / 64;

    return Semantics(
      image: true,
      label: '$name logo',
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.primaryDark,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.secondaryFill, width: 1.5),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                first.isEmpty ? '' : first[0],
                style: AppText.heading(
                  size: 26 * k,
                  weight: FontWeight.w700,
                  color: AppColors.secondaryFill,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                first,
                style: AppText.heading(
                  size: 7.5 * k,
                  weight: FontWeight.w600,
                  color: AppColors.secondaryFill,
                  height: 1.1,
                ).copyWith(letterSpacing: 1.8 * k),
              ),
              if (rest.isNotEmpty)
                Text(
                  rest,
                  style: AppText.heading(
                    size: 5 * k,
                    weight: FontWeight.w500,
                    color: AppColors.secondaryFill,
                    height: 1.1,
                  ).copyWith(letterSpacing: 1.3 * k),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Store · Posts · Reels pills bar with active solid teal and vertical divider.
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
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppDecor.cardShadows,
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        children: [
          Expanded(
            child: _Tab(
              tab: DesignerTab.store,
              selected: current == DesignerTab.store,
              onTap: onTap,
            ),
          ),
          Expanded(
            child: _Tab(
              tab: DesignerTab.post,
              selected: current == DesignerTab.post,
              onTap: onTap,
            ),
          ),
          Container(width: 1, height: 20, color: AppColors.border),
          Expanded(
            child: _Tab(
              tab: DesignerTab.reels,
              selected: current == DesignerTab.reels,
              onTap: onTap,
            ),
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
    final fg = selected ? AppColors.onPrimary : AppColors.textSecondary;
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
          height: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(ProfileTabs.icon(tab), size: 17, color: fg),
              const SizedBox(width: 7),
              Text(
                ProfileTabs.label(tab),
                style: AppText.body(
                  size: 13,
                  weight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sticky bottom actions: Get Directions + Book Appointment. [onBook]
/// `null` (booking switched off) leaves Get Directions only, or nothing
/// when there are no directions. Alone, Get Directions is the full-width
/// main button with [distanceLabel] under it.
class ProfileFooter extends StatelessWidget {
  const ProfileFooter({
    super.key,
    required this.withDirections,
    required this.onDirections,
    required this.onBook,
    this.distanceLabel,
  });

  final bool withDirections;
  final VoidCallback onDirections;
  final VoidCallback? onBook;

  /// e.g. "3.2 km · ~ 12 min drive"; `null` hides the line.
  final String? distanceLabel;

  @override
  Widget build(BuildContext context) {
    final onBook = this.onBook;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    if (onBook == null && !withDirections) {
      // Nothing to show: keep the content above the phone's nav bar.
      return SizedBox(height: bottomInset);
    }
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 12),
      child: onBook == null
          ? _DirectionsMainButton(onTap: onDirections, detail: distanceLabel)
          : withDirections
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
    );
  }
}

/// Get Directions on its own: filled, full width, with the distance and
/// drive time so the customer knows how far it is before leaving the app.
class _DirectionsMainButton extends StatelessWidget {
  const _DirectionsMainButton({required this.onTap, this.detail});

  final VoidCallback onTap;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final detail = this.detail;
    return Semantics(
      button: true,
      label: detail == null ? 'Get Directions' : 'Get Directions, $detail',
      excludeSemantics: true,
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: AppColors.onScrimLine,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: AppIcon(
                        AppIcons.navigation,
                        size: 18,
                        color: AppColors.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Get Directions',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 15,
                            weight: FontWeight.w600,
                            color: AppColors.onPrimary,
                          ),
                        ),
                        if (detail != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            detail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(
                              size: 12,
                              color: AppColors.secondaryLight,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Open Maps',
                    style: AppText.body(
                      size: 12,
                      weight: FontWeight.w600,
                      color: AppColors.onScrimMuted,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const AppIcon(
                    AppIcons.arrowRight,
                    size: 16,
                    color: AppColors.onScrimMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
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
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary, width: 1.5),
          ),
          // Shrinks to fit on small phones / large text.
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
          height: 50,
          width: double.infinity,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          // Shrinks to fit on small phones / large text.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(
                  AppIcons.calendar,
                  size: 18,
                  color: AppColors.onPrimary,
                ),
                const SizedBox(width: 8),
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
