import '../session/session.dart';
import '../session/user_role.dart';
import 'mock_backend.dart';
import 'mock_media.dart';

/// A test login the mock auth accepts.
class MockAccount {
  const MockAccount({
    required this.email,
    required this.password,
    required this.user,
  });

  final String email;
  final String password;
  final SignedInUser user;
}

/// The fixed test logins (mock mode only). Everyone testing signs in with
/// these, so every tester sees the same user and the same designer store.
///
/// | Side     | Email                    | Password       |
/// |----------|--------------------------|----------------|
/// | User     | user@designhub.test      | User@1234      |
/// | Designer | designer@designhub.test  | Designer@1234  |
/// | Designer, under review | pending@designhub.test | Designer@1234 |
///
/// The under-review login opens the status page; its first "Check Status"
/// there counts as the team approving it ([MockAuthRepository]).
///
/// The designer account owns the "Aarna Couture" store in [MockBackend], so
/// the dashboard, My Profile, own store and the customer view all show it.
abstract final class MockAccounts {
  static const user = MockAccount(
    email: 'user@designhub.test',
    password: 'User@1234',
    user: SignedInUser(
      id: 'user-rohan',
      role: UserRole.user,
      fullName: 'Rohan Kumar',
      email: 'user@designhub.test',
      city: 'Bangalore',
      avatarUrl: MockMedia.customerAvatar,
      phone: '+91 98765 11111',
    ),
  );

  static const designer = MockAccount(
    email: 'designer@designhub.test',
    password: 'Designer@1234',
    user: SignedInUser(
      id: 'designer-aarna',
      role: UserRole.designer,
      fullName: 'Aarna Singh',
      email: 'designer@designhub.test',
      city: 'Bangalore',
      avatarUrl: MockMedia.aarnaDesignerPortraitAsset,
      phone: '+91 98765 43210',
      designerId: MockBackend.signedInDesignerId,
    ),
  );

  /// A designer whose account is waiting for approval.
  static const pendingDesigner = MockAccount(
    email: 'pending@designhub.test',
    password: 'Designer@1234',
    user: SignedInUser(
      id: 'designer-aarna',
      role: UserRole.designer,
      fullName: 'Aarna Singh',
      email: 'pending@designhub.test',
      city: 'Bangalore',
      avatarUrl: MockMedia.aarnaDesignerPortraitAsset,
      phone: '+91 98765 43210',
      designerId: MockBackend.signedInDesignerId,
    ),
  );

  static const all = [user, designer, pendingDesigner];

  static MockAccount forRole(UserRole role) =>
      role == UserRole.designer ? designer : user;

  /// The account with [email] (any case), or `null`.
  static MockAccount? byEmail(String email) {
    final e = email.trim().toLowerCase();
    for (final a in all) {
      if (a.email == e) return a;
    }
    return null;
  }
}
