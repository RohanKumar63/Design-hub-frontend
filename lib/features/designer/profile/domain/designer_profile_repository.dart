import '../../../../core/media/media_picker.dart';
import 'designer_profile.dart';

/// Thrown by [DesignerProfileRepository.saveProfile] with a message that is
/// safe to show to the user.
class ProfileException implements Exception {
  const ProfileException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The designer's own profile. Mock now, backend later.
abstract interface class DesignerProfileRepository {
  Future<DesignerProfile> loadProfile();

  /// Saves the edited profile. [newAvatar] / [newBanner] are photos picked
  /// this session (uploaded by the real implementation); `null` keeps the
  /// current picture. Returns the stored profile (with the new picture URLs).
  Future<DesignerProfile> saveProfile(
    DesignerProfile profile, {
    PickedImage? newAvatar,
    PickedImage? newBanner,
  });

  /// About Me + Skills & Specializations.
  Future<DesignerExpertise> loadExpertise();

  /// Throws [ProfileException] with a message for the form.
  Future<DesignerExpertise> saveExpertise(DesignerExpertise value);

  /// Skills the designer can pick from (admin-managed list).
  Future<List<String>> loadSkillOptions();
}

/// What the designer tells clients about their work.
class DesignerExpertise {
  const DesignerExpertise({
    required this.about,
    required this.experienceYears,
    required this.languages,
    required this.skills,
    required this.specializations,
    this.awards = '',
  });

  /// Long "About me" text on the store page.
  final String about;
  final int experienceYears;
  final List<String> languages;

  /// Techniques, e.g. "Zardozi", "Hand embroidery".
  final List<String> skills;

  /// What they make, e.g. "Bridal lehengas".
  final List<String> specializations;

  /// Awards / press, free text.
  final String awards;

  DesignerExpertise copyWith({
    String? about,
    int? experienceYears,
    List<String>? languages,
    List<String>? skills,
    List<String>? specializations,
    String? awards,
  }) => DesignerExpertise(
    about: about ?? this.about,
    experienceYears: experienceYears ?? this.experienceYears,
    languages: languages ?? this.languages,
    skills: skills ?? this.skills,
    specializations: specializations ?? this.specializations,
    awards: awards ?? this.awards,
  );
}
