import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../core/widgets/soon_badge.dart';
import '../../../../../app/theme/app_colors.dart';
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

/// Back · wishlist · share row at the top of the designer page.
class ProfileTopBar extends StatelessWidget {
  const ProfileTopBar({
    super.key,
    required this.saved,
    required this.onBack,
    required this.onSave,
    required this.onShare,
  });

  final bool saved;
  final VoidCallback onBack;

  /// `null` hides the wishlist heart (the owner's own store).
  final VoidCallback? onSave;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 0),
      child: Row(
        children: [
          _IconButton(icon: AppIcons.chevronLeft, label: 'Back', onTap: onBack),
          const Spacer(),
          if (onSave != null)
            _IconButton(
              icon: saved ? AppIcons.heartFilled : AppIcons.heart,
              label: saved ? 'Remove from wishlist' : 'Save to wishlist',
              onTap: onSave!,
            ),
          _IconButton(icon: AppIcons.share, label: 'Share', onTap: onShare),
        ],
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({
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
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: AppIcon(icon, size: 26, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}

/// Logo, name + verified, Follow, rating, location and bio.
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

  /// Set for the owner: "Edit Profile" replaces Follow and the Posts /
  /// Followers counts are shown.
  final VoidCallback? onEditProfile;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final muted = AppText.body(size: 12, color: AppColors.textSecondary);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DesignerLogo(name: p.name, logoUrl: p.logoUrl),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.heading(
                              size: 20,
                              weight: FontWeight.w600,
                              color: AppColors.primary,
                              height: 26 / 20,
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
                  ),
                  const SizedBox(width: 8),
                  if (onEditProfile != null)
                    _EditProfileButton(onTap: onEditProfile!)
                  else
                    _FollowButton(following: following, onTap: onFollow),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  AppIcon(
                    AppIcons.starFilled,
                    size: 15,
                    color: AppColors.secondaryFill,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    Formatters.rating(p.rating),
                    style: AppText.body(
                      size: 12,
                      weight: FontWeight.w600,
                      color: AppColors.primary,
                      height: 16 / 12,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text('(${Formatters.reviews(p.reviewCount)})', style: muted),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  AppIcon(
                    AppIcons.mapPin,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '${p.area} • ${Formatters.distanceShort(p.distanceKm)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 11,
                        color: AppColors.textSecondary,
                        height: 15 / 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(p.bio, style: muted.copyWith(height: 18 / 12)),
              if (onEditProfile != null) ...[
                const SizedBox(height: 10),
                _OwnerStats(profile: p),
              ],
            ],
          ),
        ),
      ],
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

/// Owner's "Edit Profile" (in place of Follow).
class _EditProfileButton extends StatelessWidget {
  const _EditProfileButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Edit Profile',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIcon(
                AppIcons.pencil,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Edit Profile',
                style: AppText.body(
                  size: 12,
                  weight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "24 Posts · 12.5K Followers" for the owner.
class _OwnerStats extends StatelessWidget {
  const _OwnerStats({required this.profile});

  final DesignerProfile profile;

  @override
  Widget build(BuildContext context) {
    Widget stat(int value, String label) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Formatters.compactCount(value),
          style: AppText.heading(
            size: 17,
            weight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
        Text(
          label,
          style: AppText.body(size: 11, color: AppColors.textSecondary),
        ),
      ],
    );
    return Row(
      children: [
        stat(profile.postCount, profile.postCount == 1 ? 'Post' : 'Posts'),
        Container(
          width: 1,
          height: 28,
          margin: const EdgeInsets.symmetric(horizontal: 18),
          color: AppColors.border,
        ),
        stat(profile.followerCount, 'Followers'),
      ],
    );
  }
}

class _FollowButton extends StatelessWidget {
  const _FollowButton({required this.following, required this.onTap});

  final bool following;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: following,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: following ? AppColors.background : AppColors.primary,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary),
          ),
          child: Text(
            following ? 'Following' : 'Follow',
            style: AppText.body(
              size: 13,
              weight: FontWeight.w500,
              color: following ? AppColors.primary : AppColors.background,
            ),
          ),
        ),
      ),
    );
  }
}

/// Four speciality circles under the header (Store tab).
class ProfileCategories extends StatelessWidget {
  const ProfileCategories({super.key, required this.categories});

  final List<String> categories;

  /// Icon for a category label; unknown labels get a neutral icon.
  static String iconFor(String category) {
    final c = category.toLowerCase();
    if (c.contains('bridal')) return AppIcons.categoryDress;
    if (c.contains('custom')) return AppIcons.categoryHanger;
    if (c.contains('festive')) return AppIcons.categoryCrown;
    if (c.contains('occasion')) return AppIcons.categoryDiamond;
    return AppIcons.sparkles;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, c) in categories.indexed) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: AppIcon(
                    iconFor(c),
                    size: 24,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  c,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 11,
                    color: AppColors.primary,
                    height: 14 / 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Store · Post · Reels tab strip.
class ProfileTabs extends StatelessWidget {
  const ProfileTabs({super.key, required this.current, required this.onTap});

  final DesignerTab current;
  final ValueChanged<DesignerTab> onTap;

  static String label(DesignerTab tab) => switch (tab) {
    DesignerTab.store => 'Store',
    DesignerTab.post => 'Post',
    DesignerTab.reels => 'Reels',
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
              child: Semantics(
                button: true,
                selected: tab == current,
                child: GestureDetector(
                  onTap: () => onTap(tab),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: tab == current
                              ? AppColors.primary
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Text(
                      label(tab),
                      style: AppText.body(
                        size: 16,
                        weight: tab == current
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: tab == current
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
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
    return ColoredBox(
      color: AppColors.background,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          withDirections ? 20 : 10,
          16,
          bottomInset + 10,
        ),
        child: withDirections
            ? Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: _DirectionsButton(onTap: onDirections),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 6,
                    child: _BookButton(
                      height: 48,
                      radius: 12,
                      iconSize: 18,
                      fontSize: 13,
                      gap: 8,
                      onTap: onBook,
                    ),
                  ),
                ],
              )
            : _BookButton(
                height: 52,
                radius: 14,
                iconSize: 20,
                fontSize: 14,
                gap: 10,
                onTap: onBook,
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
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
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
                const SizedBox(width: 6),
                Text(
                  'Get Directions',
                  style: AppText.body(
                    size: 12,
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
  const _BookButton({
    required this.height,
    required this.radius,
    required this.iconSize,
    required this.fontSize,
    required this.gap,
    required this.onTap,
  });

  final double height;
  final double radius;
  final double iconSize;
  final double fontSize;
  final double gap;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: height,
          width: double.infinity,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(
                  AppIcons.calendar,
                  size: iconSize,
                  color: AppColors.background,
                ),
                SizedBox(width: gap),
                Text(
                  'Book Appointment',
                  style: AppText.body(
                    size: fontSize,
                    weight: FontWeight.w600,
                    color: AppColors.background,
                  ),
                ),
                SizedBox(width: gap),
                AppIcon(
                  AppIcons.arrowRight,
                  size: iconSize,
                  color: AppColors.background,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
