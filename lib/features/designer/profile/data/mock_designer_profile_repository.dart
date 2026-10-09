import '../../../../core/media/media_picker.dart';
import '../../../../core/mock/fake_delay.dart';
import '../domain/designer_profile.dart';
import '../domain/designer_profile_repository.dart';

/// In-memory profile with a fake delay; saved changes last until the app
/// restarts. [simulateError] makes every call fail.
class MockDesignerProfileRepository implements DesignerProfileRepository {
  const MockDesignerProfileRepository({this.simulateError = false});

  final bool simulateError;

  static DesignerProfile _current = _initial;

  /// Puts the starting profile back (tests).
  static void reset() => _current = _initial;

  static const _initial = DesignerProfile(
    fullName: 'Riya Sharma',
    displayName: 'Riya Designs',
    profession: 'Fashion Designer',
    location: 'Lucknow, Uttar Pradesh',
    email: 'riya.sharma@gmail.com',
    phone: '+91 98765 43210',
    bio:
        'Passionate fashion designer creating unique and elegant outfits for '
        'every special occasion. Specialized in bridal wear, ethnic wear and '
        'custom designs.',
    website: 'https://riyadesigns.com',
    socialLinks: {
      SocialNetwork.instagram: 'https://instagram.com/riyadesigns',
      SocialNetwork.facebook: 'https://facebook.com/riyadesigns',
      SocialNetwork.pinterest: 'https://pinterest.com/riyadesigns',
      SocialNetwork.other: 'https://behance.net/riyadesigns',
    },
    avatarUrl: 'assets/mock/designer_profile_avatar.jpg',
    bannerUrl: 'assets/mock/designer_profile_banner.jpg',
    bannerTitle: 'Designing Stories',
    bannerSubtitle: 'with Fabric',
    isVerified: true,
  );

  @override
  Future<DesignerProfile> loadProfile() async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    return _current;
  }

  @override
  Future<DesignerProfile> saveProfile(
    DesignerProfile profile, {
    PickedImage? newAvatar,
    PickedImage? newBanner,
  }) async {
    await fakeDelay(700);
    if (simulateError) {
      throw const ProfileException('Could not save your profile. Try again.');
    }
    // The real backend uploads the picked photos and returns their URLs;
    // the mock keeps the current ones.
    return _current = profile;
  }
}
