import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/config/app_features.dart';
import '../../../../core/media/media_picker.dart';
import '../../../../core/media/memory_images.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/session/session.dart';
import '../domain/user_account.dart';
import 'mock_user_account_repository.dart';
import '../../../../core/utils/names.dart';

/// The customer's account against `/api/profile` (gender, city and
/// fashion interests). The backend has no endpoints yet for the rest
/// (phone, date of birth, photo, addresses, notifications, help, password,
/// sessions, privacy), so those still come from the mock, kept on the
/// phone for this account.
///
/// The backend cannot change the name or email: Edit Profile refuses that
/// with a message instead of pretending to save it.
class ApiUserAccountRepository extends MockUserAccountRepository {
  ApiUserAccountRepository(this._api);

  final ApiClient _api;

  /// The last `profile` the server returned (its interests are sent back
  /// on every save: `PUT /api/profile` replaces the whole profile).
  Map<String, dynamic>? _profile;
  String? _serverFullName;
  String? _localNameOverride;

  Future<Map<String, dynamic>> _load() async {
    final json = await _guard(() => _api.get('/api/profile'));
    final map = json as Map<String, dynamic>;
    _profile = map['profile'] as Map<String, dynamic>?;
    _serverFullName = realName(
      map['fullName'] as String?,
      map['email'] as String?,
    );
    return map;
  }

  @override
  Future<UserDetails> loadDetails() async {
    final local = await super.loadDetails();
    final json = await _load();
    return _merge(local, json);
  }

  @override
  Future<UserDetails> saveDetails(
    UserDetails details, {
    PickedImage? newAvatar,
  }) async {
    final user = Session.user;
    // The sign-in email is fixed after sign-up; the name can change.
    if (user != null &&
        details.email.trim().toLowerCase() != user.email.trim().toLowerCase()) {
      throw const AccountException('Your email cannot be changed.');
    }
    final name = details.fullName.trim();
    // Same rule as the form: never send a bad name, even if a screen
    // forgets to check.
    if (name.isNotEmpty) {
      final problem = nameProblem(name);
      if (problem != null) throw AccountException(problem);
    }
    final rename = user != null && name.isNotEmpty && name != user.fullName;
    if (_profile == null) await _load();
    try {
      await _put(
        gender: details.gender,
        city: details.city,
        // What the customer picked on Edit Profile (setup may have skipped
        // them).
        interests: details.interests,
        fullName: rename ? name : null,
      );
      if (rename) {
        _localNameOverride = null;
        _serverFullName = name;
      }
    } on AccountException catch (e) {
      // A server that does not take `fullName` on /api/profile yet: save
      // the rest; the new name stays on this phone (BACKEND_GUIDE).
      if (rename && _rejectsName(e.message)) {
        try {
          await _put(
            gender: details.gender,
            city: details.city,
            interests: details.interests,
          );
        } on AccountException catch (e2) {
          if (details.interests.isEmpty &&
              e2.message.toLowerCase().contains('interest')) {
            throw const AccountException(interestsNeededMessage);
          }
          rethrow;
        }
        _localNameOverride = name;
        return super.saveDetails(details, newAvatar: newAvatar);
      }
      // The server requires 1–6 interests on every save (BACKEND_GUIDE).
      // Only when none were picked: any other interest error (bad code,
      // too many) is shown as the server said it, so the picker does not
      // re-open forever.
      if (details.interests.isEmpty &&
          e.message.toLowerCase().contains('interest')) {
        throw const AccountException(interestsNeededMessage);
      }
      rethrow;
    }
    await _saveLocalAvatar(newAvatar?.bytes);
    // Phone, date of birth and photo: kept on the phone (no endpoint yet).
    return super.saveDetails(details, newAvatar: newAvatar);
  }

  @override
  Future<void> saveSetup({
    Gender? gender,
    required String city,
    required Set<FashionInterest> interests,
  }) async {
    try {
      await _put(gender: gender, city: city, interests: interests);
    } on AccountException catch (e) {
      // Interests are optional at setup, but the server refuses a profile
      // without them: keep the choices on the phone and carry on; Edit
      // Profile sends them with the first interests picked.
      if (interests.isNotEmpty ||
          !e.message.toLowerCase().contains('interest')) {
        rethrow;
      }
    }
    await super.saveSetup(gender: gender, city: city, interests: interests);
  }

  /// The server refused the `fullName` field (not that the name is bad).
  static bool _rejectsName(String message) {
    final m = message.toLowerCase();
    return m.contains('fullname') ||
        m.contains('not allowed') ||
        m.contains('unknown field') ||
        m.contains('unrecognized') ||
        (m.contains('only ') && m.contains('can be updated'));
  }

  /// `PUT /api/profile`. Fields the customer has not given are left out.
  Future<void> _put({
    Gender? gender,
    required String city,
    required Set<FashionInterest> interests,
    String? fullName,
  }) async {
    final json = await _guard(
      () => _api.put(
        '/api/profile',
        body: {
          'fullName': ?fullName,
          'gender': ?_genderCode(gender),
          if (city.trim().isNotEmpty) 'location': city.trim(),
          if (interests.isNotEmpty)
            'interests': [for (final i in interests) _interestCode(i)],
        },
      ),
    );
    _profile =
        (json as Map<String, dynamic>?)?['profile'] as Map<String, dynamic>?;
  }

  // ---- Where the customer browses (the location popup) ----

  static const _locationPath = '/api/me/location';

  /// Set after `/api/me/location` answers 404, so a missing route is not
  /// asked again on every location change in this run.
  bool _noLocationRoute = false;

  /// The cities the app serves, managed on the backend: `GET /api/cities`
  /// (`["Pune", …]`, `{ cities: […] }`, `{ data: […] }` or `[{ name }]`).
  /// Never a built-in list: a failed call throws, so the picker can offer
  /// Retry; an empty answer means no cities yet.
  @override
  Future<List<String>> loadCities({String query = ''}) async {
    // `GET /api/cities?q=&limit=`: the server searches names and aliases
    // ("Royal City" → Patiala); without `q` it sends the popular ones.
    final q = query.trim();
    final json = await _api.get(
      '/api/cities',
      query: {if (q.isNotEmpty) 'q': q, 'limit': '50'},
      auth: false,
    );
    final raw = switch (json) {
      final List<dynamic> l => l,
      {'cities': final List<dynamic> l} => l,
      {'data': final List<dynamic> l} => l,
      _ => const <dynamic>[],
    };
    final seen = <String>{};
    return [
      for (final c in raw)
        if (switch (c) {
              final String s => s.trim(),
              final Map<String, dynamic> m => ApiMap(
                m,
              ).str(['name', 'city']).trim(),
              _ => '',
            }
            case final n when n.isNotEmpty && seen.add(n.toLowerCase()))
          n,
    ];
  }

  /// The choice lives on the phone only until the app restarts, so a new
  /// run (or a new phone) reads it back from the server: first
  /// `GET /api/me/location`, else the city saved on `/api/profile`.
  /// Without either, Home asks once with the location popup.
  @override
  Future<LocationPreferences> loadLocation() async {
    final local = await super.loadLocation();
    if (local.current.isSet) return local;
    if (!_noLocationRoute) {
      try {
        final json = await _api.get(_locationPath);
        if (json is Map<String, dynamic>) {
          final data = ApiMap(json).unwrap('data');
          final mode = data.str(['mode']).trim().toLowerCase();
          final city = data.str(['city']).trim();
          final lat = (data.any(['latitude']) as num?)?.toDouble();
          final lng = (data.any(['longitude']) as num?)?.toDouble();
          final address = data.str(['address']).trim();
          if (mode == 'live' && city.isNotEmpty && lat != null && lng != null) {
            return LocationPreferences(
              current: restoreLiveLocation(
                city: city,
                latitude: lat,
                longitude: lng,
                address: address,
              ),
            );
          }
          if (city.isNotEmpty) {
            return LocationPreferences(current: await super.browseCity(city));
          }
        }
      } on ApiException catch (e) {
        if (e.status == 404) _noLocationRoute = true;
      } catch (_) {
        // Fall through to the profile.
      }
    }
    try {
      final profile = (await _load())['profile'] as Map<String, dynamic>?;
      final city = (profile?['location'] as String?)?.trim();
      if (city == null || city.isEmpty) return local;
      return LocationPreferences(current: await super.browseCity(city));
    } catch (_) {
      return local;
    }
  }

  @override
  Future<CurrentLocation> useCurrentLocation() async {
    final l = await super.useCurrentLocation();
    await _send(l);
    return l;
  }

  @override
  Future<void> syncLocation() async {
    final before = Session.user;
    await super.syncLocation();
    final after = Session.user;
    // Only when the phone actually moved (or changed city).
    if (after == null ||
        after.latitude == null ||
        (before?.latitude == after.latitude &&
            before?.longitude == after.longitude &&
            before?.city == after.city)) {
      return;
    }
    final prefs = await super.loadLocation();
    await _send(prefs.current);
  }

  @override
  Future<CurrentLocation> browseCity(String city) async {
    final l = await super.browseCity(city);
    await _send(l);
    return l;
  }

  @override
  Future<CurrentLocation> setLocationEnabled({required bool enabled}) async {
    final l = await super.setLocationEnabled(enabled: enabled);
    // Turning location on goes through [useCurrentLocation], which sends.
    if (!enabled) await _send(l);
    return l;
  }

  /// Saves where the customer browses. Never fails the popup: browsing
  /// works on the phone either way, and the server catches up next time.
  /// - `PUT /api/me/location`: `{ mode: "live", latitude, longitude, city,
  ///   address }` or `{ mode: "city", city }` (BACKEND_GUIDE §9);
  /// - `PUT /api/profile` `location`: the city, on the live route, so the
  ///   choice survives a restart even before `/api/me/location` exists.
  Future<void> _send(CurrentLocation l) async {
    final user = Session.user;
    if (user == null || l.city.isEmpty) return;
    if (!_noLocationRoute) {
      try {
        await _api.put(
          _locationPath,
          body: l.enabled && user.latitude != null && user.longitude != null
              ? {
                  'mode': 'live',
                  'latitude': user.latitude,
                  'longitude': user.longitude,
                  'city': l.city,
                  if (l.address.trim().isNotEmpty) 'address': l.address.trim(),
                }
              : {'mode': 'city', 'city': l.city},
        );
      } on ApiException catch (e) {
        if (e.status == 404) _noLocationRoute = true;
      } catch (_) {
        // Offline: the next change sends it again.
      }
    }
    try {
      if (_profile == null) await _load();
      if ((_profile?['location'] as String?)?.trim() == l.city) return;
      // PUT replaces the profile: send gender and interests back as they are.
      await _put(
        gender: _gender(_profile?['gender']),
        city: l.city,
        interests: _interestsOf(_profile),
      );
    } catch (_) {
      // Kept on the phone.
    }
  }

  Future<UserDetails> _merge(UserDetails local, Map<String, dynamic> json) async {
    final profile = json['profile'] as Map<String, dynamic>?;
    final city = profile?['location'] as String?;
    if (city != null && city.isNotEmpty) Session.update(city: city);
    final serverName = realName(
      json['fullName'] as String?,
      json['email'] as String?,
    );
    final fullName =
        _localNameOverride != null &&
            _localNameOverride!.isNotEmpty &&
            serverName == _serverFullName
        ? _localNameOverride!
        : serverName.ifEmpty(local.fullName);
    if (fullName.isNotEmpty && fullName != Session.fullName) {
      Session.update(fullName: fullName);
    }
    final serverAvatar = _avatarFrom(profile) ?? _avatarFrom(json);
    if (serverAvatar != null && serverAvatar != Session.avatarUrl) {
      Session.update(avatarUrl: serverAvatar);
    } else if (serverAvatar == null) {
      await restoreLocalAvatar();
    }
    return UserDetails(
      fullName: fullName,
      email: (json['email'] as String?) ?? local.email,
      city: city ?? local.city,
      phone: local.phone,
      dateOfBirth: local.dateOfBirth,
      gender: _gender(profile?['gender']) ?? local.gender,
      avatarUrl: serverAvatar ?? Session.avatarUrl ?? local.avatarUrl,
      interests: profile == null ? local.interests : _interestsOf(profile),
    );
  }

  static String? _avatarFrom(Map<String, dynamic>? map) {
    if (map == null) return null;
    for (final key in const ['avatarUrl', 'photoUrl', 'profilePhotoUrl']) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty && value.trim() != 'null') {
        return value.trim();
      }
    }
    return null;
  }

  static Future<void> _saveLocalAvatar(Uint8List? bytes) async {
    if (bytes == null) return;
    final key = _prefsKey('user_avatar_v1');
    if (key == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, base64Encode(bytes));
    } catch (_) {}
  }

  /// Restores a customer avatar photo previously picked on this device into
  /// [MemoryImages] and updates [Session.avatarUrl]. Clears stale `memory://`
  /// references left over from an earlier process if no saved bytes exist.
  static Future<void> restoreLocalAvatar() async {
    final current = Session.avatarUrl;
    final hasLiveMemory =
        current != null &&
        current.startsWith(MemoryImages.scheme) &&
        MemoryImages.get(current) != null;
    if (hasLiveMemory) return;
    final key = _prefsKey('user_avatar_v1');
    if (key != null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(key);
        if (raw != null && raw.isNotEmpty) {
          final bytes = base64Decode(raw);
          if (bytes.isNotEmpty) {
            Session.update(avatarUrl: MemoryImages.put(bytes));
            return;
          }
        }
      } catch (_) {}
    }
    if (current != null && current.startsWith(MemoryImages.scheme)) {
      Session.update(avatarUrl: '');
    }
  }

  static Set<FashionInterest> _interestsOf(Map<String, dynamic>? profile) => {
    for (final code in (profile?['interests'] as List?) ?? const [])
      ?_interest(code),
  };

  static String? _genderCode(Gender? g) => switch (g) {
    Gender.male => 'MALE',
    Gender.female => 'FEMALE',
    // The backend has no "Other": the closest is "Prefer not to say".
    Gender.other || Gender.preferNot => 'PREFER_NOT_TO_SAY',
    null => null,
  };

  static Gender? _gender(Object? code) => switch (code) {
    'MALE' => Gender.male,
    'FEMALE' => Gender.female,
    'PREFER_NOT_TO_SAY' => Gender.preferNot,
    _ => null,
  };

  static String _interestCode(FashionInterest i) => switch (i) {
    FashionInterest.ethnicWear => 'ETHNIC_WEAR',
    FashionInterest.westernWear => 'WESTERN_WEAR',
    FashionInterest.indoWestern => 'INDO_WESTERN',
    FashionInterest.bridalWear => 'BRIDAL_WEAR',
    FashionInterest.customDesign => 'CUSTOM_DESIGN',
  };

  static FashionInterest? _interest(Object? code) =>
      {for (final i in FashionInterest.values) _interestCode(i): i}[code];

  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      throw AccountException(e.message);
    }
  }

  @override
  Future<String> deleteAccount({required String password}) async {
    if (password.isEmpty) {
      throw const AccountException(
        'Password is required to delete your account',
      );
    }
    final json = await _guard(
      () => _api.post('/api/auth/delete-account', body: {'password': password}),
    );
    final map = json is Map<String, dynamic> ? json : const <String, dynamic>{};
    return (map['message'] as String?) ??
        'Your account has been scheduled for permanent deletion in 3 days and you have been logged out. Log in again within 3 days to cancel deletion and restore your account.';
  }

  @override
  Future<void> changePassword({
    required String current,
    required String next,
  }) => _guard(
    () => _api.put(
      '/api/me/password',
      body: {
        'currentPassword': current,
        'newPassword': next,
        'confirmPassword': next,
      },
    ),
  );

  // ---- Active device sessions (Login Activity) ----

  @override
  Future<List<LoginSession>> loadSessions() async {
    final json = await _guard(() => _api.get('/api/me/sessions'));
    return _parseSessions(json);
  }

  @override
  Future<List<LoginSession>> signOutSession(String id) async {
    final json = await _guard(
      () => _api.delete('/api/me/sessions/${Uri.encodeComponent(id)}'),
    );
    return _parseSessions(json);
  }

  @override
  Future<List<LoginSession>> signOutOtherSessions() async {
    final json = await _guard(() => _api.delete('/api/me/sessions/others'));
    return _parseSessions(json);
  }

  static List<LoginSession> _parseSessions(dynamic json) {
    final map =
        json is Map<String, dynamic> ? json : const <String, dynamic>{};
    final raw = map['sessions'];
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map<String, dynamic>) _sessionFromJson(item),
    ];
  }

  static LoginSession _sessionFromJson(Map<String, dynamic> m) {
    final rawDate = m['lastActive'] as String?;
    final lastActive =
        (rawDate == null ? null : DateTime.tryParse(rawDate)?.toLocal()) ??
        DateTime.now();
    return LoginSession(
      id: '${m['id'] ?? ''}',
      device:
          (m['device'] as String?)?.trim().ifEmpty('Unknown device') ??
          'Unknown device',
      place:
          (m['place'] as String?)?.trim().ifEmpty('Unknown location') ??
          'Unknown location',
      lastActive: lastActive,
      isCurrent: m['isCurrent'] == true,
      isPhone: (m['isPhone'] as bool?) ?? true,
    );
  }

  // ---- Help, notifications & privacy (persisted per user on device) ----

  @override
  Future<HelpContent> loadHelp() async {
    final base = await super.loadHelp();
    final booking = AppFeatures.instance.booking;
    return HelpContent(
      email: 'help@flaunze.com',
      phone: '+91-9818645382',
      hours: '10 AM - 7 PM',
      faqs: booking
          ? base.faqs
          : [
              for (final f in base.faqs)
                if (f.id != 'book' && f.id != 'payment') f,
            ],
    );
  }

  static String? _prefsKey(String prefix) {
    if (!Session.isSignedIn || Session.isGuest) return null;
    final id = Session.user?.id.trim() ?? '';
    return id.isEmpty ? null : '${prefix}_$id';
  }

  @override
  Future<NotificationPreferences> loadNotifications() async {
    final key = _prefsKey('notif_prefs_v1');
    if (key == null) return super.loadNotifications();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw);
        if (map is Map<String, dynamic>) {
          final allowAll = map['allowAll'] != false;
          final offNames = (map['off'] as List?)?.whereType<String>().toSet() ?? const <String>{};
          final off = {
            for (final s in NotificationSetting.values)
              if (offNames.contains(s.name)) s,
          };
          final value = NotificationPreferences(allowAll: allowAll, off: off);
          await super.saveNotifications(value);
          return value;
        }
      }
    } catch (_) {}
    return super.loadNotifications();
  }

  @override
  Future<void> saveNotifications(NotificationPreferences value) async {
    await super.saveNotifications(value);
    final key = _prefsKey('notif_prefs_v1');
    if (key == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        key,
        jsonEncode({
          'allowAll': value.allowAll,
          'off': [for (final s in value.off) s.name],
        }),
      );
    } catch (_) {}
  }

  @override
  Future<PrivacySettings> loadPrivacy() async {
    final key = _prefsKey('privacy_prefs_v1');
    if (key == null) return super.loadPrivacy();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw);
        if (map is Map<String, dynamic>) {
          final value = PrivacySettings(
            personalizedRecommendations:
                map['personalizedRecommendations'] != false,
            shareUsageData: map['shareUsageData'] != false,
            showProfileToDesigners: map['showProfileToDesigners'] != false,
          );
          await super.savePrivacy(value);
          return value;
        }
      }
    } catch (_) {}
    return super.loadPrivacy();
  }

  @override
  Future<void> savePrivacy(PrivacySettings value) async {
    await super.savePrivacy(value);
    final key = _prefsKey('privacy_prefs_v1');
    if (key == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        key,
        jsonEncode({
          'personalizedRecommendations': value.personalizedRecommendations,
          'shareUsageData': value.shareUsageData,
          'showProfileToDesigners': value.showProfileToDesigners,
        }),
      );
    } catch (_) {}
  }
}
