import '../../../../core/media/media_picker.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/session/session.dart';
import '../domain/user_account.dart';
import 'mock_user_account_repository.dart';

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
    if (user != null &&
        (details.fullName.trim() != user.fullName.trim() ||
            details.email.trim().toLowerCase() !=
                user.email.trim().toLowerCase())) {
      throw const AccountException(
        'Changing your name or email is not available yet.',
      );
    }
    if (_profile == null) await _load();
    await _put(
      gender: details.gender,
      city: details.city,
      interests: _interestsOf(_profile),
    );
    // Phone, date of birth and photo: kept on the phone (no endpoint yet).
    return super.saveDetails(details, newAvatar: newAvatar);
  }

  @override
  Future<void> saveSetup({
    Gender? gender,
    required String city,
    required Set<FashionInterest> interests,
  }) async {
    await _put(gender: gender, city: city, interests: interests);
    await super.saveSetup(gender: gender, city: city, interests: interests);
  }

  /// `PUT /api/profile`. Fields the customer has not given are left out.
  Future<void> _put({
    Gender? gender,
    required String city,
    required Set<FashionInterest> interests,
  }) async {
    final json = await _guard(
      () => _api.put(
        '/api/profile',
        body: {
          'gender': ?_genderCode(gender),
          if (city.trim().isNotEmpty) 'location': city.trim(),
          if (interests.isNotEmpty)
            'interests': [for (final i in interests) _interestCode(i)],
        },
      ),
    );
    _profile = (json as Map<String, dynamic>?)?['profile']
        as Map<String, dynamic>?;
  }

  static UserDetails _merge(UserDetails local, Map<String, dynamic> json) {
    final profile = json['profile'] as Map<String, dynamic>?;
    final city = profile?['location'] as String?;
    if (city != null && city.isNotEmpty) Session.update(city: city);
    return UserDetails(
      fullName: (json['fullName'] as String?) ?? local.fullName,
      email: (json['email'] as String?) ?? local.email,
      city: city ?? local.city,
      phone: local.phone,
      dateOfBirth: local.dateOfBirth,
      gender: _gender(profile?['gender']) ?? local.gender,
      avatarUrl: local.avatarUrl,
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

  static FashionInterest? _interest(Object? code) => {
    for (final i in FashionInterest.values) _interestCode(i): i,
  }[code];

  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      throw AccountException(e.message);
    }
  }
}
