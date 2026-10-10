import 'designer_profile.dart';

/// Source of designer profiles. Screens only depend on this interface.
abstract interface class DesignerRepository {
  Future<DesignerProfile> loadProfile(String id);

  /// Every service of a designer, with details for the popup: the
  /// "Our Services" page (`GET /designers/{id}/services`). Throws
  /// [DesignerNotFoundException] for an unknown id.
  Future<List<DesignerService>> loadServices(String designerId);
}

/// The designer id does not exist (removed, or a broken link).
class DesignerNotFoundException implements Exception {
  const DesignerNotFoundException(this.id);

  final String id;

  @override
  String toString() => 'DesignerNotFoundException($id)';
}
