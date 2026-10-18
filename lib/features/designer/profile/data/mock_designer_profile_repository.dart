import '../../../../core/media/media_picker.dart';
import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_accounts.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../../../core/mock/mock_media.dart';
import '../../../../core/session/session.dart';
import '../domain/designer_profile.dart';
import '../domain/designer_profile_repository.dart';

/// In-memory profile with a fake delay; saved changes last until the app
/// restarts. [simulateError] makes every call fail.
class MockDesignerProfileRepository implements DesignerProfileRepository {
  const MockDesignerProfileRepository({this.simulateError = false});

  final bool simulateError;

  static DesignerProfile? _saved;

  /// Puts the starting profile back (tests).
  static void reset() {
    _saved = null;
    _expertise.clear();
  }

  /// About Me + Skills per store (in memory).
  static final Map<String, DesignerExpertise> _expertise = {};

  /// The signed-in designer: owner details from their account, brand
  /// details from their store, so My Profile, the dashboard and the store
  /// page all show the same designer.
  static DesignerProfile get _current => _saved ?? _fromAccount();

  static DesignerProfile _fromAccount() {
    final user = Session.user?.designerId != null
        ? Session.user!
        : MockAccounts.designer.user;
    final store = MockBackend.designer(user.designerId!)!;
    final handle = store.handle.replaceAll('.', '');
    return DesignerProfile(
      fullName: user.fullName,
      displayName: store.name,
      profession: 'Fashion Designer',
      location: store.city,
      email: user.email,
      phone: user.phone ?? '',
      bio: store.bio,
      website: 'https://$handle.in',
      socialLinks: {
        SocialNetwork.instagram: 'https://instagram.com/$handle',
        SocialNetwork.facebook: 'https://facebook.com/$handle',
        SocialNetwork.pinterest: 'https://pinterest.com/$handle',
      },
      avatarUrl: user.avatarUrl,
      bannerUrl: MockMedia.profileBanner,
      bannerTitle: 'Designing Stories',
      bannerSubtitle: 'with Fabric',
      isVerified: store.isVerified,
    );
  }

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
    // The "server" keeps the account and the store in step.
    final storeId =
        Session.user?.designerId ?? MockAccounts.designer.user.designerId!;
    MockBackend.updateDesigner(
      storeId,
      name: profile.displayName,
      bio: profile.bio,
      city: profile.location,
    );
    Session.update(fullName: profile.fullName);
    return _saved = profile;
  }

  @override
  Future<DesignerExpertise> loadExpertise() async {
    await fakeDelay(300);
    if (simulateError) throw const ProfileException('Could not load.');
    final id = MockBackend.currentDesignerId;
    final d = MockBackend.designer(id);
    return _expertise[id] ??
        DesignerExpertise(
          about: d?.bio ?? '',
          experienceYears: 8,
          languages: const ['English', 'Hindi', 'Kannada'],
          skills: const ['Zardozi', 'Hand embroidery', 'Draping'],
          specializations: d?.categories ?? const [],
        );
  }

  @override
  Future<DesignerExpertise> saveExpertise(DesignerExpertise value) async {
    await fakeDelay(500);
    if (simulateError) {
      throw const ProfileException('Could not save. Please try again.');
    }
    if (value.about.trim().length < 30) {
      throw const ProfileException(
        'Write at least 30 characters about your work.',
      );
    }
    if (value.experienceYears < 0 || value.experienceYears > 60) {
      throw const ProfileException('Enter your years of experience (0–60).');
    }
    _expertise[MockBackend.currentDesignerId] = value;
    return value;
  }

  @override
  Future<List<String>> loadSkillOptions() async {
    await fakeDelay(200);
    return const [
      'Zardozi',
      'Hand embroidery',
      'Machine embroidery',
      'Aari work',
      'Gota patti',
      'Mirror work',
      'Draping',
      'Pattern making',
      'Fabric dyeing',
      'Block printing',
      'Tailoring',
      'Alterations',
      'Bridal styling',
      'Menswear tailoring',
    ];
  }
}
