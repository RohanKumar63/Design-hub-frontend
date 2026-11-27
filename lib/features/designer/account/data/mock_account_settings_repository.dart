import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_accounts.dart';
import '../../../../core/session/session.dart';
import '../domain/account_settings.dart';

/// In-memory settings with a fake delay.
/// - [simulateError]: every call fails.
/// - [wrongPassword]: typing this as the current password is rejected, so the
///   error message can be tried without a backend.
class MockAccountSettingsRepository implements AccountSettingsRepository {
  const MockAccountSettingsRepository({this.simulateError = false});

  final bool simulateError;

  static const wrongPassword = 'wrongpassword';

  static const _initial = NotificationSettings(
    push: true,
    email: true,
    sms: false,
    bookingConfirmations: true,
    reviews: true,
    promotions: false,
    quietHoursEnabled: false,
    quietFromMinutes: 22 * 60,
    quietToMinutes: 7 * 60,
  );

  static NotificationSettings _settings = _initial;

  /// Puts the starting settings back (tests).
  static void reset() => _settings = _initial;

  Future<void> _guard([int ms = 500]) async {
    await fakeDelay(ms);
    if (simulateError) {
      throw const AccountException('Something went wrong. Please try again.');
    }
  }

  @override
  Future<NotificationSettings> loadNotificationSettings() async {
    await _guard();
    return _settings;
  }

  @override
  Future<NotificationSettings> saveNotificationSettings(
    NotificationSettings settings,
  ) async {
    await _guard(600);
    return _settings = settings;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required bool signOutOtherDevices,
  }) async {
    await _guard(700);
    if (currentPassword == wrongPassword) {
      throw const AccountException('Your current password is incorrect.');
    }
  }

  @override
  Future<String> deleteAccount({required String password}) async {
    await _guard(900);
    if (password.isEmpty) {
      throw const AccountException(
        'Password is required to delete your account',
      );
    }
    if (password == wrongPassword) {
      throw const AccountException('Invalid password');
    }
    return 'Your account has been scheduled for permanent deletion in 3 days and you have been logged out. Log in again within 3 days to cancel deletion and restore your account.';
  }

  /// Reasons given when deactivating (read by tests).
  static final List<String> deactivations = [];

  @override
  Future<void> deactivateAccount({
    required String reason,
    String password = '',
  }) async {
    await _guard(700);
    if (password.isNotEmpty && password == wrongPassword) {
      throw const AccountException('Invalid password');
    }
    deactivations.add(reason);
  }

  @override
  Future<String> requestDataExport() async {
    await _guard(600);
    return Session.user?.email ?? MockAccounts.designer.user.email;
  }
}
