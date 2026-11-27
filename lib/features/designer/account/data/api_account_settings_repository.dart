import '../../../../core/network/api_client.dart';
import '../domain/account_settings.dart';
import 'mock_account_settings_repository.dart';

/// Designer account settings against the backend API.
///
/// Password changes (`PUT /api/me/password`), account deactivation
/// (`POST /api/auth/designer/deactivate`), and permanent account deletion
/// (`POST /api/auth/delete-account`) call the backend; the remaining settings
/// fall back to [MockAccountSettingsRepository] until their endpoints are ready.
class ApiAccountSettingsRepository extends MockAccountSettingsRepository {
  ApiAccountSettingsRepository(this._api);

  final ApiClient _api;

  @override
  Future<void> deactivateAccount({
    required String reason,
    String password = '',
  }) async {
    if (password.isEmpty) {
      throw const AccountException(
        'Password is required to deactivate your account',
      );
    }
    try {
      await _api.post(
        '/api/auth/designer/deactivate',
        body: {
          'password': password,
          if (reason.trim().isNotEmpty) 'reason': reason.trim(),
        },
      );
    } on ApiException catch (e) {
      throw AccountException(e.message);
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required bool signOutOtherDevices,
  }) async {
    try {
      await _api.put(
        '/api/me/password',
        body: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
          'confirmPassword': newPassword,
        },
      );
    } on ApiException catch (e) {
      throw AccountException(e.message);
    }
  }

  @override
  Future<String> deleteAccount({required String password}) async {
    if (password.isEmpty) {
      throw const AccountException(
        'Password is required to delete your account',
      );
    }
    try {
      final json = await _api.post(
        '/api/auth/delete-account',
        body: {'password': password},
      );
      final map =
          json is Map<String, dynamic> ? json : const <String, dynamic>{};
      return (map['message'] as String?) ??
          'Your account has been scheduled for permanent deletion in 3 days and you have been logged out. Log in again within 3 days to cancel deletion and restore your account.';
    } on ApiException catch (e) {
      throw AccountException(e.message);
    }
  }
}
