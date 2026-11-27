import 'package:flutter/foundation.dart';

import 'session_store.dart';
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
    this.deletionCancelled = false,
    this.reactivated = false,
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

  /// Set to `true` when logging in during the 3-day deletion grace period.
  final bool deletionCancelled;

  /// Set to `true` when a deactivated designer logs back in.
  final bool reactivated;

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  SignedInUser copyWith({
    String? fullName,
    String? email,
    String? city,
    String? country,
    String? avatarUrl,
    double? latitude,
    double? longitude,
    bool? deletionCancelled,
    bool? reactivated,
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
    deletionCancelled: deletionCancelled ?? this.deletionCancelled,
    reactivated: reactivated ?? this.reactivated,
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
/// The login is kept in [store] (encrypted on the phone), so the app stays
/// signed in across restarts until the user logs out. Login tokens live
/// here and in the store only: screens never read them, only the API
/// client does ([accessToken]).
abstract final class Session {
  /// Side of the app picked on the role screen (before signing in).
  static UserRole role = UserRole.user;

  static SignedInUser? _user;
  static AuthTokens? _tokens;

  /// Set only by [startGuest]: a real account is never a guest, whatever
  /// its id.
  static bool _guest = false;

  static SignedInUser? get user => _user;
  static bool get isSignedIn => _user != null;

  /// Id of the browse-only visitor ("Skip" on Welcome / Login).
  static const guestId = 'guest';

  /// Browsing without an account: Home, search, stores, Feed and Reels
  /// open; likes, follows, saves, coins and the account need a login
  /// (`requireAccount`). Never saved on the phone and has no tokens.
  static bool get isGuest => _guest && _user != null;

  /// Skip: a customer session without an account (ends on app restart,
  /// [signIn] or [signOut]).
  static void startGuest() {
    // Someone still signed in (e.g. Login reached with a session): a full
    // logout first, so their saved login and data never reach the guest.
    if (_user != null && !_guest) signOut();
    _guest = true;
    _user = const SignedInUser(
      id: guestId,
      role: UserRole.user,
      fullName: '',
      email: '',
      city: '',
    );
    _tokens = null;
    _staged = null;
    role = UserRole.user;
    _changes.value++;
  }

  /// Where the login survives restarts. The app sets [SecureSessionStore]
  /// in `main()`; tests keep the in-memory one.
  static SessionStore store = MemorySessionStore();

  /// For the API client's `Authorization` header only.
  static String? get accessToken => _tokens?.accessToken;
  static String? get refreshToken => _tokens?.refreshToken;

  /// Run after every sign-out (the app clears cached images and the
  /// previous user's in-memory data). Errors are ignored.
  static final List<Future<void> Function()> signOutHooks = [];

  /// App start: puts back the login saved by [signIn]. Returns it, or
  /// `null` when nobody is signed in.
  static Future<SignedInUser?> restore() async {
    final saved = await store.read();
    if (saved == null) return null;
    _guest = false;
    _user = saved.user;
    _tokens = saved.tokens;
    role = saved.user.role;
    _changes.value++;
    return saved.user;
  }

  /// The API client got fresh tokens (refresh): keep them.
  static void updateTokens(AuthTokens tokens) {
    _tokens = tokens;
    _save();
  }

  static void _save() {
    final u = _user;
    // A guest is never kept: reopening the app shows Welcome again.
    if (u == null || _guest) return;
    store.write(StoredSession(user: u, tokens: _tokens)).catchError((_) {
      // Could not save: the app still works, it just asks to log in again
      // next time.
    });
  }

  /// Fires when the signed-in account or one of its details changes, so
  /// headers and location-based lists refresh (`ListenableBuilder`).
  static Listenable get changes => _changes;
  static final _changes = ValueNotifier<int>(0);

  /// Tokens a backend login received, waiting for the screen's [signIn]
  /// (the screens only pass the account; see [stageTokens]).
  static AuthTokens? _staged;

  /// The API login keeps its tokens here; the next [signIn] takes them.
  static void stageTokens(AuthTokens tokens) => _staged = tokens;

  /// Run with the ending login's tokens on [signOut], before they are
  /// forgotten (the API ends the session on the server). Errors are
  /// ignored.
  static final List<Future<void> Function(AuthTokens tokens)> revokeHooks = [];

  /// [tokens] come from the backend login (the mock has none); without
  /// them the ones from [stageTokens] are used.
  static void signIn(SignedInUser user, {AuthTokens? tokens}) {
    _guest = false;
    _user = user;
    _tokens = tokens ?? _staged;
    _staged = null;
    role = user.role;
    _changes.value++;
    _save();
  }

  /// The server returned newer details for the same account (app start):
  /// keeps the tokens.
  static void refreshProfile(SignedInUser user) {
    if (_user?.id != user.id) return;
    _user = user;
    role = user.role;
    _changes.value++;
    _save();
  }

  /// Logout / account deleted: forgets the user and tokens in memory and
  /// on the phone, then runs [signOutHooks].
  static void signOut() {
    final ending = _tokens;
    if (ending != null) {
      for (final hook in revokeHooks) {
        hook(ending).catchError((_) {});
      }
    }
    _user = null;
    _tokens = null;
    _guest = false;
    _changes.value++;
    store.clear().catchError((_) {});
    for (final hook in signOutHooks) {
      hook().catchError((_) {});
    }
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
    if (changed) {
      _changes.value++;
      _save();
    }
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
}
