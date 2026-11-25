import '../../../../core/mock/fake_delay.dart';
import '../domain/store_setup_models.dart';
import '../domain/store_setup_repository.dart';

/// Local stand-in with a fake delay. [simulateError] makes publishing fail.
class MockStoreSetupRepository implements StoreSetupRepository {
  const MockStoreSetupRepository({this.simulateError = false});

  final bool simulateError;

  @override
  Future<void> publish(StoreSetupDraft draft) async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
  }

  /// The mock designer already has a store.
  @override
  Future<bool> needsSetup() async => false;

  /// Nothing on the mock server: Basic Info uses what this phone kept
  /// from sign-up.
  @override
  Future<StoreBasicInfo?> loadSignupDetails() async => null;
}
