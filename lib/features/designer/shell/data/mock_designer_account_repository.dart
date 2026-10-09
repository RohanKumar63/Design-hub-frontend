import '../../../../core/mock/fake_delay.dart';
import '../domain/designer_account.dart';

class MockDesignerAccountRepository implements DesignerAccountRepository {
  const MockDesignerAccountRepository({this.simulateError = false});

  final bool simulateError;

  @override
  Future<DesignerAccount> loadAccount() async {
    await fakeDelay(200);
    if (simulateError) throw Exception('Mock error');
    return const DesignerAccount(
      name: 'Arjun Mehra',
      avatarUrl: 'assets/mock/designer_owner_avatar.jpg',
      unreadNotifications: 3,
    );
  }
}
