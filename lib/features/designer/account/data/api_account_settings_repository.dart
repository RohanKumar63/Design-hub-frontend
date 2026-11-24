import '../../../../core/network/api_client.dart';
import '../domain/account_settings.dart';
import 'mock_account_settings_repository.dart';

/// Designer account settings wired to the backend API.
/// Falls back to [MockAccountSettingsRepository] for endpoints not yet
/// implemented on the server, while [deleteAccount] calls the real backend.
class ApiAccountSettingsRepository extends MockAccountSettingsRepository {
  const ApiAccountSettingsRepository(this._api);

  final ApiClient _api;

  @override
  Future<void> deleteAccount() async {
    try {
      await _api.delete('/api/designer/account');
    } on ApiException catch (e) {
      if (e.status == 404 || e.status == 405) {
        try {
          await _api.delete('/api/me');
        } on ApiException catch (fallbackError) {
          throw AccountException(fallbackError.message);
        }
      } else {
        throw AccountException(e.message);
      }
    }
  }
}
