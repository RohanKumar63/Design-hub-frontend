import '../../../../core/media/media_picker.dart';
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

  Future<Map<String, dynamic>> _load() async {
    final json = await _guard(() => _api.get('/api/profile'));
    final map = json as Map<String, dynamic>;
    _profile = map['profile'] as Map<String, dynamic>?;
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
    } on AccountException catch (e) {
      // A server that does not take `fullName` on /api/profile yet: save
      // the rest; the new name stays on this phone (BACKEND_GUIDE).
      if (rename && _rejectsName(e.message)) {
        await _put(
          gender: details.gender,
          city: details.city,
          interests: details.interests,
        );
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
        m.contains('unrecognized');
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
    final city = await _serverCity();
    if (city == null || city.isEmpty) return local;
    return LocationPreferences(current: await super.browseCity(city));
  }

  /// The city the server last saved for this customer, or `null`.
  Future<String?> _serverCity() async {
    if (!_noLocationRoute) {
      try {
        final json = await _api.get(_locationPath);
        if (json is Map<String, dynamic>) {
          final city = ApiMap(json).unwrap('data').str(['city']).trim();
          if (city.isNotEmpty) return city;
        }
      } on ApiException catch (e) {
        if (e.status == 404) _noLocationRoute = true;
      } catch (_) {
        // Fall through to the profile.
      }
    }
    try {
      final profile = (await _load())['profile'] as Map<String, dynamic>?;
      return (profile?['location'] as String?)?.trim();
    } catch (_) {
      return null;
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
                  'address': l.address,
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

  static UserDetails _merge(UserDetails local, Map<String, dynamic> json) {
    final profile = json['profile'] as Map<String, dynamic>?;
    final city = profile?['location'] as String?;
    if (city != null && city.isNotEmpty) Session.update(city: city);
    return UserDetails(
      fullName: realName(
        json['fullName'] as String?,
        json['email'] as String?,
      ).ifEmpty(local.fullName),
      email: (json['email'] as String?) ?? local.email,
      city: city ?? local.city,
      phone: local.phone,
      dateOfBirth: local.dateOfBirth,
      gender: _gender(profile?['gender']) ?? local.gender,
      avatarUrl: local.avatarUrl,
      interests: profile == null ? local.interests : _interestsOf(profile),
    );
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

  @override
  Future<void> deleteAccount({required String password}) async {
    await _guard(() async {
      try {
        await _api.delete('/api/profile', body: {'password': password});
      } on ApiException catch (e) {
        if (e.status == 404 || e.status == 405) {
          await _api.delete('/api/me', body: {'password': password});
        } else {
          rethrow;
        }
      }
    });
  }

  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      throw AccountException(e.message);
    }
  }
}
