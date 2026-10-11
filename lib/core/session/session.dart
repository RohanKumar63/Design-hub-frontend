import 'package:flutter/foundation.dart';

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
    this.latitude,
    this.longitude,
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

  /// Last device position; `null` until located (or with location off).
  final double? latitude;
  final double? longitude;
  final String? avatarUrl;
  final String? phone;

  /// Designers only: their store (designer) id.
  final String? designerId;

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  SignedInUser copyWith({
    String? fullName,
    String? email,
    String? city,
    String? country,
    String? avatarUrl,
    double? latitude,
    double? longitude,
  }) => SignedInUser(
    id: id,
    role: role,
    fullName: fullName ?? this.fullName,
    email: email ?? this.email,
    city: city ?? this.city,
    country: country ?? this.country,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    avatarUrl: avatarUrl ?? this.avatarUrl,
    phone: phone,
    designerId: designerId,
  );

  /// Same account with the device position forgotten.
  SignedInUser withoutPosition() => SignedInUser(
    id: id,
    role: role,
    fullName: fullName,
    email: email,
    city: city,
    country: country,
    avatarUrl: avatarUrl,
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

  /// Fires when the signed-in account or one of its details changes, so
  /// headers and location-based lists refresh (`ListenableBuilder`).
  static Listenable get changes => _changes;
  static final _changes = ValueNotifier<int>(0);

  static void signIn(SignedInUser user) {
    _user = user;
    role = user.role;
    _changes.value++;
  }

  static void signOut() {
    _user = null;
    _changes.value++;
  }

  /// Profile setup / edit changed some details (`null` = keep).
  static void update({
    String? fullName,
    String? email,
    String? city,
    String? country,
    String? avatarUrl,
    double? latitude,
    double? longitude,
  }) {
    final u = _user;
    if (u == null) return;
    final next = u.copyWith(
      fullName: fullName,
      email: email,
      city: city,
      country: country,
      avatarUrl: avatarUrl,
      latitude: latitude,
      longitude: longitude,
    );
    final changed =
        next.fullName != u.fullName ||
        next.email != u.email ||
        next.city != u.city ||
        next.country != u.country ||
        next.avatarUrl != u.avatarUrl ||
        next.latitude != u.latitude ||
        next.longitude != u.longitude;
    _user = next;
    if (changed) _changes.value++;
  }

  /// Location was turned off: distances are no longer measured from the
  /// phone.
  static void clearPosition() {
    final u = _user;
    if (u == null || u.latitude == null) return;
    _user = u.withoutPosition();
    _changes.value++;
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
