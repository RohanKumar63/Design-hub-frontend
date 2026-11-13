import 'store_setup_models.dart';

/// Publishing failed with a message that is safe to show (e.g. the
/// server's "Price must be a positive amount").
class StoreSetupException implements Exception {
  const StoreSetupException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Sends the finished store setup to the backend.
abstract interface class StoreSetupRepository {
  /// Publishes the store. Throws [StoreSetupException] (or another
  /// [Exception]) when the backend rejects it.
  Future<void> publish(StoreSetupDraft draft);

  /// Signed-in designer: `true` while their store is not set up yet, so
  /// the login opens store setup instead of the dashboard.
  Future<bool> needsSetup();

  /// What the server kept from the designer's sign-up (brand, category
  /// and, once it keeps them, mobile and address), to start Basic Info
  /// with. `null` when there is nothing. Empty fields are `''`.
  Future<StoreBasicInfo?> loadSignupDetails();
}
