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
  static DesignerExpertise? _savedExpertise;

  /// Puts the starting profile back (tests).
  static void reset() {
    _saved = null;
    _savedExpertise = null;
    MockBackend.resetOwners();
  }

  /// The signed-in designer: owner details from their account, brand
  /// details from their store, so My Profile, the dashboard and the store
  /// page all show the same designer.
  static DesignerProfile get _current => _saved ?? _fromAccount();

  static DesignerProfile _fromAccount() {
    final user = Session.user?.designerId != null
        ? Session.user!
        : MockAccounts.designer.user;
    final store = MockBackend.designer(MockBackend.currentDesignerId);
    if (store == null) {
      // Production: nothing invented; the server's answer fills it in.
      return DesignerProfile(
        fullName: user.fullName,
        displayName: '',
        profession: '',
        location: '',
        email: user.email,
        phone: user.phone ?? '',
        assistantPhone: '',
        bio: '',
        website: '',
        socialLinks: const {},
        avatarUrl: user.avatarUrl,
      );
    }
    return DesignerProfile(
      fullName: user.fullName,
      displayName: store.name,
      profession: 'Fashion Designer',
      location: store.city,
      email: user.email,
      phone: user.phone ?? '',
      assistantPhone: MockBackend.assistantPhoneOf(store.id) ?? '',
      bio: store.bio,
      website: MockBackend.linksOf(store.id)['website'] ?? '',
      socialLinks: {
        for (final n in SocialNetwork.values)
          n: ?MockBackend.linksOf(store.id)[_key(n)],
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
    final storeId = MockBackend.currentDesignerId;
    MockBackend.updateDesigner(
      storeId,
      name: profile.displayName,
      bio: profile.bio,
      city: profile.location,
    );
    Session.update(fullName: profile.fullName);
    final store = MockBackend.designer(storeId);
    if (store != null) {
      MockBackend.updateOwner(
        storeId,
        MockBackend.ownerOf(store).copyWith(name: profile.fullName),
      );
    }
    MockBackend.updateAssistantPhone(storeId, profile.assistantPhone);
    MockBackend.updateSocialLinks(storeId, {
      for (final MapEntry(:key, :value) in profile.socialLinks.entries)
        if (value.trim().isNotEmpty) _key(key): value.trim(),
      if ((profile.website?.trim() ?? '').isNotEmpty)
        'website': profile.website!.trim(),
    });
    return _saved = profile;
  }

  @override
  Future<DesignerExpertise> loadExpertise() async {
    await fakeDelay(300);
    if (simulateError) throw const ProfileException('Could not load.');
    final id = MockBackend.currentDesignerId;
    final d = MockBackend.designer(id);
    if (d == null) {
      return _savedExpertise ??
          const DesignerExpertise(
            about: '',
            experienceYears: 0,
            languages: [],
            skills: [],
            specializations: [],
          );
    }
    final o = MockBackend.ownerOf(d);
    return DesignerExpertise(
      about: o.about ?? d.bio,
      experienceYears: o.experienceYears,
      languages: o.languages,
      skills: o.skills,
      specializations: o.specializations ?? d.categories,
    );
  }

  @override
  Future<DesignerExpertise> saveExpertise(DesignerExpertise value) async {
    await fakeDelay(500);
    if (simulateError) {
      throw const ProfileException('Could not save. Please try again.');
    }
    if (value.experienceYears < 0 || value.experienceYears > 60) {
      throw const ProfileException('Enter your years of experience (0–60).');
    }
    final id = MockBackend.currentDesignerId;
    final d = MockBackend.designer(id);
    if (d != null) {
      MockBackend.updateOwner(
        id,
        MockBackend.ownerOf(d).copyWith(
          about: value.about,
          experienceYears: value.experienceYears,
          languages: value.languages,
          skills: value.skills,
          specializations: value.specializations,
        ),
      );
    } else {
      _savedExpertise = value;
    }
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

  /// Backend key of a network ('other' = any other site).
  static String _key(SocialNetwork n) => n.name;
}
