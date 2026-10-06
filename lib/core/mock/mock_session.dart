/// Stand-in for the logged-in user until a real auth provider exists.
// TODO(confirm): replace with an auth provider (PRD §5).
abstract final class MockSession {
  static String fullName = 'Rohan';
  static String firstName = 'Rohan';
  static String city = 'Bangalore';
  static String country = 'India';
  static int unreadNotifications =
      1; // TODO(confirm): from a notifications repository
}
