import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../core/widgets/hide_on_scroll.dart';
import '../../domain/designer_account.dart';
import '../widgets/designer_bottom_nav.dart';
import '../widgets/designer_top_bar.dart';

/// Wraps every designer-section page with the single [DesignerBottomNav] and
/// loads the signed-in [DesignerAccount] once for all page headers.
///
/// The bar (and each page's top bar) slides away while a page is scrolled
/// down and comes back on a scroll up, at the top, on a tab switch and on
/// any navigation.
class DesignerShell extends StatefulWidget {
  const DesignerShell({
    super.key,
    required this.navigationShell,
    this.accountRepository,
    this.location = '',
  });

  final StatefulNavigationShell navigationShell;

  /// Current address; a change (push, back, tab) brings the bar back.
  final String location;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerAccountRepository? accountRepository;

  @override
  State<DesignerShell> createState() => _DesignerShellState();
}

class _DesignerShellState extends State<DesignerShell> {
  DesignerAccountRepository get _accountRepository =>
      widget.accountRepository ?? Services.instance.designerAccount;

  DesignerAccount? _account;
  final _chrome = ChromeVisibility();

  @override
  void initState() {
    super.initState();
    _loadAccount();
  }

  @override
  void didUpdateWidget(DesignerShell old) {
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

  Future<void> _loadAccount() async {
    try {
      var account = await _accountRepository.loadAccount();
      if ((account.avatarUrl == null || account.avatarUrl!.isEmpty) &&
          widget.accountRepository == null) {
        try {
          final p = await Services.instance.designerProfile.loadProfile();
          if (p.avatarUrl case final url? when url.isNotEmpty) {
            account = DesignerAccount(
              storeId: account.storeId,
              name: account.name,
              avatarUrl: url,
              unreadNotifications: account.unreadNotifications,
            );
          }
        } catch (_) {
          // Keep account without avatar if profile fetch fails.
        }
      }
      if (mounted) setState(() => _account = account);
    } catch (_) {
      // Headers fall back to a neutral avatar and no badge.
    }
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.navigationShell;
    return DesignerAccountScope(
      account: _account,
      child: Scaffold(
        backgroundColor: AppColors.background,
        extendBody: true,
        body: HideOnScroll(visibility: _chrome, child: shell),
        bottomNavigationBar: HideOnScrollBar(
          visibility: _chrome,
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 8),
            child: DesignerBottomNav(
              currentTab: DesignerTab.values[shell.currentIndex],
              onSelected: (tab) {
                _chrome.show();
                shell.goBranch(
                  tab.index,
                  initialLocation: tab.index == shell.currentIndex,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
