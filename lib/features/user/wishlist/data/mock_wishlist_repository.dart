import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../discovery/data/mock_discovery_repository.dart';
import '../../discovery/domain/discovery_models.dart';
import '../domain/wishlist_repository.dart';

/// Keeps the saved ids in memory until the app restarts (a new sign-in
/// starts empty). [simulateError] makes every call fail.
class MockWishlistRepository implements WishlistRepository {
  MockWishlistRepository({this.simulateError = false});

  final bool simulateError;

  /// Saved ids, oldest first.
  final List<String> _saved = [];

  Future<void> _guard(int ms) async {
    await fakeDelay(ms);
    if (simulateError) throw Exception('Mock error');
  }

  @override
  Future<Set<String>> loadSavedIds() async {
    await _guard(150);
    return {..._saved};
  }

  @override
  Future<List<DesignerSummary>> loadWishlist() async {
    await _guard(300);
    return [
      for (final id in _saved.reversed)
        if (MockBackend.designer(id) case final d?)
          MockDiscoveryRepository.summaryOf(d),
    ];
  }

  @override
  Future<void> setSaved(String designerId, {required bool saved}) async {
    await _guard(200);
    _saved.remove(designerId);
    if (saved) _saved.add(designerId);
  }
}
