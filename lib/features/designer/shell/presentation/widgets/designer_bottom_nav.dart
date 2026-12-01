import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/app_features.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/responsive.dart';

/// Tabs of the designer section, in display order. Branch order in
/// `app_router.dart` must match.
enum DesignerTab {
  home('Home', AppIcons.house),
  bookings('Bookings', AppIcons.calendar),
  services('New Arrivals', AppIcons.briefcase),
  portfolio('Collection', AppIcons.image),
  profile('Profile', AppIcons.user);

  const DesignerTab(this.label, this.icon);

  final String label;
  final String icon;
}

/// The one navigation bar of the designer section (Figma 360:280).
class DesignerBottomNav extends StatelessWidget {
  const DesignerBottomNav({
    super.key,
    required this.currentTab,
    required this.onSelected,
  });

  final DesignerTab currentTab;
  final ValueChanged<DesignerTab> onSelected;

  @override
  Widget build(BuildContext context) {
    // Labels follow the system text size up to 1.3×; beyond that the bar
    // would no longer fit five tabs.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: ResponsiveCenter(
        maxWidth: 560,
        child: Container(
        height: 72,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        // Bookings only while booking is switched on.
        child: BookingFeature(
          builder: (context, booking) => Row(
            children: [
              for (final tab in DesignerTab.values)
                if (booking || tab != DesignerTab.bookings)
                  Expanded(
                    child: _NavItem(
                      tab: tab,
                      selected: tab == currentTab,
                      onTap: () => onSelected(tab),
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
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final DesignerTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.primaryLight : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(tab.icon, size: 20, color: color),
                const SizedBox(height: 4),
                // Shrinks to fit rather than cutting the word ("Booki…").
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    tab.label,
                    maxLines: 1,
                    softWrap: false,
                    style: AppText.body(
                      size: 10,
                      weight: FontWeight.w700,
                      color: color,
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
