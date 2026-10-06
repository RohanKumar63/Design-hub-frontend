import 'discovery_models.dart';

/// Source of the home feed. Screens only depend on this interface; swap the
/// mock for a real implementation later without touching the UI.
abstract interface class DiscoveryRepository {
  Future<HomeFeed> loadHomeFeed({required String city});
}
