import 'designer_profile.dart';

/// Source of designer profiles. Screens only depend on this interface.
abstract interface class DesignerRepository {
  Future<DesignerProfile> loadProfile(String id);
}
