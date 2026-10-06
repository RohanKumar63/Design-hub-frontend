import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/theme/app_colors.dart';
import '../widgets/user_bottom_nav.dart';

/// Wraps every user-section page with the single [UserBottomNav].
/// Pages are the branches of the [StatefulNavigationShell].
class UserShell extends StatelessWidget {
  const UserShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: UserBottomNav(
          currentTab: UserTab.values[navigationShell.currentIndex],
          onSelected: (tab) => navigationShell.goBranch(
            tab.index,
            initialLocation: tab.index == navigationShell.currentIndex,
          ),
        ),
      ),
    );
  }
}
