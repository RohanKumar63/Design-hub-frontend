import 'package:flutter/material.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../user/designer_profile/presentation/screens/designer_profile_screen.dart';
import '../../../../user/designer_profile/presentation/widgets/profile_header.dart';
import '../../../shell/domain/designer_account.dart';

/// DESIGNER: their own store. It is the same page customers see
/// ([DesignerProfileScreen]) in owner mode, so both always match; only the
/// tools differ (edit / pin / delete posts and reels, create buttons).
class MyStoreScreen extends StatefulWidget {
  const MyStoreScreen({
    super.key,
    this.initialTab = DesignerTab.store,
    this.accountRepository,
  });

  final DesignerTab initialTab;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerAccountRepository? accountRepository;

  @override
  State<MyStoreScreen> createState() => _MyStoreScreenState();
}

class _MyStoreScreenState extends State<MyStoreScreen> {
  DesignerAccountRepository get _accountRepository =>
      widget.accountRepository ?? Services.instance.designerAccount;

  late Future<DesignerAccount> _account = _accountRepository.loadAccount();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DesignerAccount>(
      future: _account,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: TextButton(
                onPressed: () =>
                    setState(() => _account = _accountRepository.loadAccount()),
                child: Text(
                  'Could not load your store. Retry',
                  style: AppText.body(size: 14, color: AppColors.primary),
                ),
              ),
            ),
          );
        }
        return DesignerProfileScreen(
          designerId: snapshot.requireData.storeId,
          initialTab: widget.initialTab,
          viewer: StoreViewer.owner,
        );
      },
    );
  }
}
