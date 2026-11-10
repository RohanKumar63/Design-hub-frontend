import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_accounts.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../../../core/session/user_role.dart';
import '../../../../core/session/session.dart';
import '../domain/designer_account.dart';

class MockDesignerAccountRepository implements DesignerAccountRepository {
  const MockDesignerAccountRepository({this.simulateError = false});

  final bool simulateError;

  @override
  Future<DesignerAccount> loadAccount() async {
    await fakeDelay(200);
    if (simulateError) throw Exception('Mock error');
    final signedIn = Session.user;
    final user = signedIn != null && signedIn.role == UserRole.designer
        ? signedIn
        : MockAccounts.designer.user;
    return DesignerAccount(
      storeId: user.designerId ?? user.id,
      name: user.fullName,
      avatarUrl: user.avatarUrl,
      // Sample unread count only with sample data.
      unreadNotifications: MockBackend.sampleData ? 3 : 0,
    );
  }
}
