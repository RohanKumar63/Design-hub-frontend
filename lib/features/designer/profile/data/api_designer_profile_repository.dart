import '../../../../core/media/media_picker.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/session/session.dart';
import '../domain/designer_profile.dart';
import '../domain/designer_profile_repository.dart';
import 'mock_designer_profile_repository.dart';

/// The designer's own profile against `/api/designer/profile` (details,
/// `PUT /photo` and `PUT /banner`, multipart field `image`).
///
/// Sends `assistantPhone` in `PUT /api/designer/profile` (and retries without
/// it if an older server rejects the field). Not on the server yet: YouTube
/// link and expertise / skills. The server's Instagram link has no field in
/// the app; it is kept as it is when saving.
class ApiDesignerProfileRepository extends MockDesignerProfileRepository {
  ApiDesignerProfileRepository(this._api);

  final ApiClient _api;

  static const _path = '/api/designer/profile';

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
