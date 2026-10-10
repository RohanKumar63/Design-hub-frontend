import 'user_role.dart';

/// The account that is signed in, as returned by the auth backend.
class SignedInUser {
  const SignedInUser({
    required this.id,
    required this.role,
    required this.fullName,
    required this.email,
    required this.city,
    this.country = 'India',
    this.avatarUrl,
    this.phone,
    this.designerId,
  });

  final String id;
  final UserRole role;
  final String fullName;
  final String email;
  final String city;
  final String country;
  final String? avatarUrl;
  final String? phone;

  /// Designers only: their store (designer) id.
  final String? designerId;

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  SignedInUser copyWith({String? fullName, String? city, String? avatarUrl}) =>
      SignedInUser(
        id: id,
        role: role,
        fullName: fullName ?? this.fullName,
        email: email,
        city: city ?? this.city,
        country: country,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        phone: phone,
        designerId: designerId,
      );
}

/// Who is using the app right now. Login fills it, logout clears it; screens
/// read the name / city / avatar from here instead of keeping their own copy.
///
/// `TODO(backend)`: also keep the auth token here (and in secure storage) so
/// the API repositories can send it.
abstract final class Session {
  /// Side of the app picked on the role screen (before signing in).
  static UserRole role = UserRole.user;

  static SignedInUser? _user;

  static SignedInUser? get user => _user;
  static bool get isSignedIn => _user != null;

  static void signIn(SignedInUser user) {
    _user = user;
    role = user.role;
  }

  static void signOut() => _user = null;

  /// Profile setup / edit changed the name or city.
  static void update({String? fullName, String? city, String? avatarUrl}) {
    final u = _user;
    if (u != null) {
      _user = u.copyWith(fullName: fullName, city: city, avatarUrl: avatarUrl);
    }
  }

  // Shortcuts for headers. Neutral values when nobody is signed in (e.g. a
  // deep link in development); real screens are behind login.
  static String get fullName => _user?.fullName ?? '';
  static String get firstName => _user?.firstName ?? 'there';
  static String get city => _user?.city ?? 'Bangalore';
  static String get country => _user?.country ?? 'India';
  static String? get avatarUrl => _user?.avatarUrl;

  // TODO(confirm): from a notifications repository.
  static int unreadNotifications = 1;
}
