import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../core/config/app_features.dart';
import '../../../../../core/state/data_refresh.dart';
import '../../../../../core/widgets/hide_on_scroll.dart';
import '../widgets/user_bottom_nav.dart';

/// Wraps every user-section page with the single [UserBottomNav].
/// Pages are the branches of the [StatefulNavigationShell].
///
/// The bar slides away while a page is scrolled down and comes back on a
/// scroll up, at the top, on a tab switch and on any navigation. Reels keeps
/// it on screen.
class UserShell extends StatefulWidget {
  const UserShell({
    super.key,
    required this.navigationShell,
    this.location = '',
  });

  final StatefulNavigationShell navigationShell;

  /// Current address; a change (push, back, tab) brings the bar back.
  final String location;

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> {
  final _chrome = ChromeVisibility();

  @override
  void didUpdateWidget(UserShell old) {
    super.didUpdateWidget(old);
    if (old.location != widget.location ||
        old.navigationShell.currentIndex !=
            widget.navigationShell.currentIndex) {
      _chrome.show();
    }
  }

  @override
  void dispose() {
    _chrome.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.navigationShell;
    final tab = UserTab.values[shell.currentIndex];
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: HideOnScroll(
        visibility: _chrome,
        enabled: tab != UserTab.reels,
        child: shell,
      ),
      // Reels is full screen (its Back goes to Home), like Instagram.
      bottomNavigationBar: tab == UserTab.reels
          ? null
          : HideOnScrollBar(
              visibility: _chrome,
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.only(bottom: 8),
                child: UserBottomNav(
                  currentTab: tab,
                  // Booking off: Coins (My Wallet) takes the Bookings slot.
                  coinsSelected:
                      !AppFeatures.instance.booking &&
                      widget.location.startsWith(AppRoutes.userCoins),
                  onCoins: () {
                    _chrome.show();
                    context.go(AppRoutes.userCoins);
                  },
                  onSelected: (t) {
                    _chrome.show();
                    DataRefresh.instance.trigger();
                    shell.goBranch(
                      t.index,
                      initialLocation: t.index == shell.currentIndex,
                    );
                  },
                ),
              ),
            ),
    );
  }
}
