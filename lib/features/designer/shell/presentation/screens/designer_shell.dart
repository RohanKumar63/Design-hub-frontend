import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../domain/designer_account.dart';
import '../widgets/designer_bottom_nav.dart';
import '../widgets/designer_top_bar.dart';

/// Wraps every designer-section page with the single [DesignerBottomNav] and
/// loads the signed-in [DesignerAccount] once for all page headers.
class DesignerShell extends StatefulWidget {
  const DesignerShell({
    super.key,
    required this.navigationShell,
    this.accountRepository,
  });

  final StatefulNavigationShell navigationShell;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerAccountRepository? accountRepository;

  @override
  State<DesignerShell> createState() => _DesignerShellState();
}

class _DesignerShellState extends State<DesignerShell> {
  DesignerAccountRepository get _accountRepository =>
      widget.accountRepository ?? Services.instance.designerAccount;

  DesignerAccount? _account;

  @override
  void initState() {
    super.initState();
    _loadAccount();
  }

  Future<void> _loadAccount() async {
    try {
      final account = await _accountRepository.loadAccount();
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
        backgroundColor: AppColors.panelBg,
        extendBody: true,
        body: shell,
        bottomNavigationBar: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 8),
          child: DesignerBottomNav(
            currentTab: DesignerTab.values[shell.currentIndex],
            onSelected: (tab) => shell.goBranch(
              tab.index,
              initialLocation: tab.index == shell.currentIndex,
            ),
          ),
        ),
      ),
    );
  }
}
