import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/app_features.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/responsive.dart';
import '../../../../../core/content/app_banners.dart';

/// Tabs of the user section, in display order. [reels] is the raised centre
/// button and has no label. While booking is switched off the [bookings]
/// slot shows Coins (My Wallet) instead, so the bar keeps its shape.
enum UserTab { home, feed, reels, bookings, profile }

/// The one navigation bar used by every user-section page.
/// Floating capsule with a protruding Reels button (Figma 569:53).
class UserBottomNav extends StatelessWidget {
  const UserBottomNav({
    super.key,
    required this.currentTab,
    required this.onSelected,
    this.reelsThumbnailUrl,
    this.onCoins,
    this.coinsSelected = false,
  });

  /// The Coins item shown in place of Bookings while booking is off.
  final VoidCallback? onCoins;

  /// My Wallet is open (Coins is highlighted, not Profile).
  final bool coinsSelected;

  /// Latest reel picture from the backend. `null` shows the bundled artwork
  /// (or a backend override of [BannerSlot.navReels]).
  final String? reelsThumbnailUrl;

  final UserTab currentTab;
  final ValueChanged<UserTab> onSelected;

  @override
  Widget build(BuildContext context) {
    // Labels follow the system text size up to 1.3×; beyond that the bar
    // would no longer fit its tabs.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: ResponsiveCenter(
        maxWidth: 520,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11),
          child: SizedBox(
          height: 96,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 24,
                height: 72,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _NavItem(
                        label: 'Home',
                        iconAsset: AppIcons.house,
                        selected: currentTab == UserTab.home,
                        onTap: () => onSelected(UserTab.home),
                      ),
                      _NavItem(
                        label: 'Feed',
                        iconAsset: AppIcons.newspaper,
                        selected: currentTab == UserTab.feed,
                        onTap: () => onSelected(UserTab.feed),
                      ),
                      const SizedBox(width: 64),
                      BookingFeature(
                        builder: (context, booking) => booking
                            ? _NavItem(
                                label: 'Bookings',
                                iconAsset: AppIcons.calendarDays,
                                selected: currentTab == UserTab.bookings,
                                onTap: () => onSelected(UserTab.bookings),
                              )
                            : _NavItem(
                                label: 'Coins',
                                iconAsset: AppIcons.coins,
                                selected: coinsSelected,
                                onTap: onCoins ?? () {},
                              ),
                      ),
                      _NavItem(
                        label: 'Profile',
                        iconAsset: AppIcons.user,
                        selected:
                            currentTab == UserTab.profile && !coinsSelected,
                        onTap: () => onSelected(UserTab.profile),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 6,
                left: 0,
                right: 0,
                child: Center(
                  child: _ReelsButton(
                    thumbnailUrl: reelsThumbnailUrl,
                    selected: currentTab == UserTab.reels,
                    onTap: () => onSelected(UserTab.reels),
                  ),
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

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.iconAsset,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String iconAsset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Flexible + scale-down: on phones narrower than the design (360 and
    // below) the four tabs shrink a little instead of overflowing.
    return Flexible(
      child: FittedBox(fit: BoxFit.scaleDown, child: _tab()),
    );
  }

  Widget _tab() {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primaryLight : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: AppIcon(iconAsset, size: 20, color: AppColors.primary),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: AppText.body(
                  size: 10,
                  weight: FontWeight.w600,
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

class _ReelsButton extends StatelessWidget {
  const _ReelsButton({
    required this.thumbnailUrl,
    required this.selected,
    required this.onTap,
  });

  final String? thumbnailUrl;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Reels',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 64,
          height: 72,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.onPrimary, width: 4),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 12,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                thumbnailUrl == null
                    ? const BannerImage(BannerSlot.navReels)
                    : AppImage(
                        thumbnailUrl,
                        fallbackAsset: BannerSlot.navReels.fallbackAsset,
                      ),
                const ColoredBox(color: AppColors.scrimLight),
                Center(
                  child: AppIcon(
                    AppIcons.circlePlay,
                    size: 24,
                    color: AppColors.surface,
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
