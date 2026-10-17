import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_accounts.dart';
import '../../../../core/session/session.dart';
import '../domain/designer_account.dart';

class MockDesignerAccountRepository implements DesignerAccountRepository {
  const MockDesignerAccountRepository({this.simulateError = false});

  final bool simulateError;

  @override
  Future<DesignerAccount> loadAccount() async {
    await fakeDelay(200);
    if (simulateError) throw Exception('Mock error');
    final user = Session.user?.designerId != null
        ? Session.user!
        : MockAccounts.designer.user;
    return DesignerAccount(
      storeId: user.designerId!,
      name: user.fullName,
      avatarUrl: user.avatarUrl,
      unreadNotifications: 3,
    );
  }
}
