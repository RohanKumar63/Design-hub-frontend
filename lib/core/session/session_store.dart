import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'session.dart';
import 'user_role.dart';

/// Login tokens from the backend. Kept only in [SessionStore] and in
/// [Session] memory; screens never see them.
class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;
}

/// What survives an app restart: the signed-in profile and its tokens.
class StoredSession {
  const StoredSession({required this.user, this.tokens});

  final SignedInUser user;
  final AuthTokens? tokens;
}

/// Where the login is kept between app launches.
abstract interface class SessionStore {
  Future<StoredSession?> read();
  Future<void> write(StoredSession session);

  /// Wipes everything (logout, account deleted).
  Future<void> clear();
}

/// Tests and previews: nothing touches the phone's storage.
class MemorySessionStore implements SessionStore {
  StoredSession? _saved;

  @override
  Future<StoredSession?> read() async => _saved;

  @override
  Future<void> write(StoredSession session) async => _saved = session;

  @override
  Future<void> clear() async => _saved = null;
}

/// The app: encrypted storage. Android uses keys held in the Android
/// Keystore (AES-GCM); iOS uses the Keychain, readable only after the
/// phone's first unlock and only on this device (never synced or restored
/// to another phone).
class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
              synchronizable: false,
            ),
          );

  final FlutterSecureStorage _storage;

  static const _userKey = 'session.user';
  static const _accessKey = 'session.accessToken';
  static const _refreshKey = 'session.refreshToken';

  /// Plain (not secret) flag in app preferences. The iOS Keychain outlives
  /// an uninstall; when this flag is missing the app was (re)installed, so
  /// any old login left in the Keychain is wiped instead of reused.
  static const _installedFlag = 'app.installed';

  bool _checkedInstall = false;

  Future<void> _wipeAfterReinstall() async {
    if (_checkedInstall) return;
    _checkedInstall = true;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_installedFlag) ?? false) return;
    await _storage.deleteAll();
    await prefs.setBool(_installedFlag, true);
  }

  @override
  Future<StoredSession?> read() async {
    try {
      await _wipeAfterReinstall();
      final raw = await _storage.read(key: _userKey);
      if (raw == null) return null;
      final user = signedInUserFromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      final access = await _storage.read(key: _accessKey);
      final refresh = await _storage.read(key: _refreshKey);
      return StoredSession(
        user: user,
        tokens: access == null || refresh == null
            ? null
            : AuthTokens(accessToken: access, refreshToken: refresh),
      );
    } catch (e) {
      // Unreadable (e.g. keys reset by the OS): start signed out, and do
      // not leave half-readable data behind.
      if (kDebugMode) debugPrint('Session restore failed; signing out.');
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(StoredSession session) async {
    await _wipeAfterReinstall();
    await _storage.write(
      key: _userKey,
      value: jsonEncode(signedInUserToJson(session.user)),
    );
    final t = session.tokens;
    if (t == null) {
      await _storage.delete(key: _accessKey);
      await _storage.delete(key: _refreshKey);
    } else {
      await _storage.write(key: _accessKey, value: t.accessToken);
      await _storage.write(key: _refreshKey, value: t.refreshToken);
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.deleteAll();
    } catch (_) {
      // Nothing more the app can do; the in-memory session is gone anyway.
    }
  }
}

/// Only the profile fields screens need. The phone's position is left out
/// on purpose (it is located again after a restart), and there is no
/// password field at all.
Map<String, Object?> signedInUserToJson(SignedInUser u) => {
  'id': u.id,
  'role': u.role.name,
  'fullName': u.fullName,
  'email': u.email,
  'city': u.city,
  'country': u.country,
  'avatarUrl': u.avatarUrl,
  'phone': u.phone,
  'designerId': u.designerId,
};

SignedInUser signedInUserFromJson(Map<String, dynamic> j) => SignedInUser(
  id: j['id'] as String,
  role: UserRole.values.byName(j['role'] as String),
  fullName: j['fullName'] as String,
  email: j['email'] as String,
  city: j['city'] as String,
  country: j['country'] as String? ?? 'India',
  avatarUrl: j['avatarUrl'] as String?,
  phone: j['phone'] as String?,
  designerId: j['designerId'] as String?,
);
