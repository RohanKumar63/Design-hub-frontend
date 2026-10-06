import 'user_profile.dart';

/// Source of the signed-in user's profile. The mock is swapped for a real
/// data source later without touching the screen.
abstract interface class ProfileRepository {
  Future<UserProfile> loadProfile();
}
