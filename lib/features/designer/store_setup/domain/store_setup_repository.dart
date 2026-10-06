import 'store_setup_models.dart';

/// Sends the finished store to the backend. The mock is swapped for a real
/// data source later without touching the screens.
abstract interface class StoreSetupRepository {
  /// Publishes the store. Throws an [Exception] when the backend rejects it.
  Future<void> publish(StoreSetupDraft draft);
}
