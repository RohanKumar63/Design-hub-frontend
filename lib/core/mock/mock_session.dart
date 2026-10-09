import '../session/user_role.dart';

/// Stand-in for the logged-in user until a real auth provider exists.
// TODO(confirm): replace with an auth provider (PRD §5).
abstract final class MockSession {
  /// Which side of the app is signed in / being signed in (set on the role screen).
  static UserRole role = UserRole.user;

  static String fullName = 'Rohan';
  static String firstName = 'Rohan';
  static String city = 'Bangalore';
  static String? avatarUrl = 'assets/mock/feed_user_avatar.png';
  static String country = 'India';
  static int unreadNotifications =
      1; // TODO(confirm): from a notifications repository
}
