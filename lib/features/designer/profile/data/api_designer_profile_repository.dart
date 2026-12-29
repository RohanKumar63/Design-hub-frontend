import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/media/media_picker.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/session/session.dart';
import '../../store_setup/data/api_designer_store.dart';
import '../domain/designer_profile.dart';
import '../domain/designer_profile_repository.dart';
import 'mock_designer_profile_repository.dart';

/// The designer's own profile against `/api/designer/profile` (details,
/// `PUT /photo` and `PUT /banner`, multipart field `image`).
///
/// Sends `assistantPhone` in `PUT /api/designer/profile` (and retries without
/// it if an older server rejects the field). Also connects About Me and
/// Skills & Specializations to `/api/designer/expertise` and
/// `/api/catalog/skills`, falling back to device-scoped local storage when
/// those routes return 404.
class ApiDesignerProfileRepository extends MockDesignerProfileRepository {
  ApiDesignerProfileRepository(this._api, {this.store});

  final ApiClient _api;
  final ApiDesignerStore? store;

  static const _path = '/api/designer/profile';
  static const _expertisePath = '/api/designer/expertise';
  static const _skillsCatalogPath = '/api/catalog/skills';

  /// The last profile the server returned (keeps fields the app does not
  /// edit, e.g. the Instagram link).
  ApiMap? _last;

  @override
  Future<DesignerProfile> loadProfile() async {
    final local = await super.loadProfile();
    final m = ApiMap(await _api.get(_path) as Map<String, dynamic>)
        .unwrap('profile');
    _last = m;
    final loaded = _profile(m, local);
    if (loaded.avatarUrl case final url? when url.isNotEmpty) {
      Session.update(avatarUrl: url);
    }
    return loaded;
  }

  @override
  Future<DesignerProfile> saveProfile(
    DesignerProfile profile, {
    PickedImage? newAvatar,
    PickedImage? newBanner,
  }) async {
    try {
      final body = <String, Object>{
        'fullName': profile.fullName,
        'displayName': profile.displayName,
        'profession': profile.profession,
        'location': profile.location,
        'phoneNumber': profile.phone,
        'assistantPhone': profile.assistantPhone,
        'bio': profile.bio,
        'website': profile.website ?? '',
        'instagramUrl': _last?.str(['instagramUrl']) ?? '',
        'facebookUrl': profile.socialLinks[SocialNetwork.facebook] ?? '',
        'pinterestUrl': profile.socialLinks[SocialNetwork.pinterest] ?? '',
        'otherUrl': profile.socialLinks[SocialNetwork.other] ?? '',
      };
      Object? json;
      try {
        json = await _api.put(_path, body: body);
      } on ApiException catch (e) {
        // Older servers reject unknown fields like assistantPhone: retry
        // without it so the rest of the profile still saves.
        final msg = e.message.toLowerCase();
        if ((e.status == 400 || e.status == 422) &&
            msg.contains('assistantphone')) {
          body.remove('assistantPhone');
          json = await _api.put(_path, body: body);
        } else {
          rethrow;
        }
      }
      if (newAvatar != null) await _image('$_path/photo', newAvatar);
      if (newBanner != null) await _image('$_path/banner', newBanner);
      if (json is Map<String, dynamic>) _last = ApiMap(json).unwrap('profile');
    } on ApiException catch (e) {
      throw ProfileException(e.message);
    }
    // Assistant number (fallback when server lacks field) and YouTube: kept locally.
    await super.saveProfile(profile);
    Session.update(fullName: profile.fullName);
    return loadProfile();
  }

  @override
  Future<DesignerExpertise> loadExpertise() async {
    DesignerExpertise? loaded;
    try {
      final json = await _api.get(_expertisePath);
      if (json is Map<String, dynamic>) {
        final root = ApiMap(json).unwrap('data').unwrap('expertise');
        loaded = _expertiseFromMap(root);
        await _saveLocalExpertise(loaded);
      }
    } on ApiException catch (e) {
      if (e.status != 404) {
        throw ProfileException(e.message);
      }
    } catch (_) {
      // Fall through to local/profile fallback when expertise endpoint is absent.
    }

    loaded ??= await _loadLocalExpertise();

    var about = loaded?.about ?? '';
    var years = loaded?.experienceYears ?? 0;
    if (about.trim().isEmpty) {
      final cachedBio = _last?.str(['bio']) ?? '';
      if (cachedBio.isNotEmpty) {
        about = cachedBio;
      } else {
        try {
          final profile = await loadProfile();
          if (profile.bio.trim().isNotEmpty) about = profile.bio;
        } catch (_) {}
      }
    }
    if (years <= 0) {
      years = await _initialStoreExperience();
    }

    if (loaded != null) {
      return DesignerExpertise(
        about: about,
        experienceYears: years,
        languages: loaded.languages,
        skills: loaded.skills,
        specializations: loaded.specializations,
        awards: loaded.awards,
      );
    }

    return DesignerExpertise(
      about: about,
      experienceYears: years,
      languages: const [],
      skills: const [],
      specializations: const [],
    );
  }

  Future<int> _initialStoreExperience() async {
    final cached =
        _last?.number(['yearsOfExperience', 'experienceYears']).toInt() ?? 0;
    if (cached > 0) return cached;
    final storeRepo = store;
    if (storeRepo == null) return 0;
    try {
      final s = await storeRepo.load();
      final info = s.unwrap('basicInfo');
      final fromInfo = info
          .number(['yearsOfExperience', 'experienceYears'])
          .toInt();
      if (fromInfo > 0) return fromInfo;
      return s.number(['yearsOfExperience', 'experienceYears']).toInt();
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<DesignerExpertise> saveExpertise(DesignerExpertise value) async {
    final body = _expertiseToJson(value);
    try {
      final json = await _api.put(_expertisePath, body: body);
      final saved = json is Map<String, dynamic>
          ? _expertiseFromMap(ApiMap(json).unwrap('data').unwrap('expertise'))
          : value;
      await _saveLocalExpertise(saved);
      return saved;
    } on ApiException catch (e) {
      if (e.status != 404) {
        throw ProfileException(e.message);
      }
    }
    await _saveLocalExpertise(value);
    return value;
  }

  @override
  Future<List<String>> loadSkillOptions() async {
    try {
      final json = await _api.get(_skillsCatalogPath, auth: false);
      final list = switch (json) {
        final List l => l,
        final Map<String, dynamic> m =>
          (m['skills'] ?? m['data']) as List? ?? const [],
        _ => const [],
      };
      final names = [
        for (final item in list)
          if (item is String && item.trim().isNotEmpty)
            item.trim()
          else if (item is Map<String, dynamic>)
            ApiMap(item).str(['name', 'title', 'label']).trim(),
      ].where((s) => s.isNotEmpty).toList();
      if (names.isNotEmpty) return names;
    } catch (_) {
      // Fallback to built-in tailoring & embroidery skills list.
    }
    return super.loadSkillOptions();
  }

  static String? get _expertisePrefsKey {
    final id = Session.user?.designerId ?? Session.user?.id;
    if (id == null || id.trim().isEmpty) return null;
    return 'designer_expertise_v1_${id.trim()}';
  }

  Future<DesignerExpertise?> _loadLocalExpertise() async {
    final key = _expertisePrefsKey;
    if (key == null) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return _expertiseFromMap(ApiMap(decoded));
      }
    } catch (_) {}
    return null;
  }

  Future<void> _saveLocalExpertise(DesignerExpertise value) async {
    final key = _expertisePrefsKey;
    if (key == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(_expertiseToJson(value)));
    } catch (_) {}
  }

  static Map<String, Object> _expertiseToJson(DesignerExpertise value) => {
    'about': value.about,
    'experienceYears': value.experienceYears,
    'languages': value.languages,
    'skills': value.skills,
    'specializations': value.specializations,
    'awards': value.awards,
  };

  static DesignerExpertise _expertiseFromMap(ApiMap m) {
    List<String> strList(String key) => [
      for (final item in (m.any([key]) as List?) ?? const [])
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ];
    return DesignerExpertise(
      about: m.str(['about', 'bio']),
      experienceYears: m.number(['experienceYears', 'yearsOfExperience']).toInt(),
      languages: strList('languages'),
      skills: strList('skills'),
      specializations: strList('specializations'),
      awards: m.str(['awards']),
    );
  }

  Future<void> _image(String path, PickedImage image) => _api.upload(
    path,
    'image',
    [UploadFile.bytes(image.name, image.bytes)],
    method: 'PUT',
  );

  /// Photo and banner are served (with the login token) from fixed paths;
  /// a version stamp makes a replaced picture load again.
  static String? _picture(ApiMap m, List<String> urlKeys, String path) {
    final url = m.strOrNull(urlKeys);
    if (url != null) return url;
    final has = m.any(['has${path.split('/').last.capitalised}']);
    if (has == false) return null;
    final stamp = m.str(['updatedAt'], '0');
    return '$_path/${path.split('/').last}?v=${Uri.encodeComponent(stamp)}';
  }

  static DesignerProfile _profile(ApiMap m, DesignerProfile local) {
    String? link(String key) => m.strOrNull([key]);
    return local.copyWith(
      fullName: m.str(['fullName'], local.fullName),
      displayName: m.str(['displayName', 'businessName'], local.displayName),
      profession: m.str(['profession'], local.profession),
      location: m.str(['location'], local.location),
      email: m.str(['email'], local.email),
      phone: m.str(['phoneNumber', 'phone'], local.phone),
      assistantPhone: m.str(['assistantPhone', 'storePhone'], local.assistantPhone),
      bio: m.str(['bio'], local.bio),
      website: link('website') ?? '',
      socialLinks: {
        SocialNetwork.facebook: ?link('facebookUrl'),
        SocialNetwork.pinterest: ?link('pinterestUrl'),
        SocialNetwork.other: ?link('otherUrl'),
        SocialNetwork.youtube: ?local.socialLinks[SocialNetwork.youtube],
      },
      avatarUrl: _picture(m, ['photoUrl', 'profilePhotoUrl'], 'photo'),
      bannerUrl: _picture(m, ['bannerUrl'], 'banner'),
    );
  }
}

extension on String {
  String get capitalised =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}
