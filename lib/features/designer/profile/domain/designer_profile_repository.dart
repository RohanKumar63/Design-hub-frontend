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
}
