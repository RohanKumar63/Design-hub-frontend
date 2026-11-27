/// How and about what the designer wants to be notified.
class NotificationSettings {
  const NotificationSettings({
    required this.push,
    required this.email,
    required this.sms,
    required this.bookingConfirmations,
    required this.reviews,
    required this.promotions,
    required this.quietHoursEnabled,
    required this.quietFromMinutes,
    required this.quietToMinutes,
  });

  // Channels
  final bool push;
  final bool email;
  final bool sms;

  // Types
  final bool bookingConfirmations;
  final bool reviews;
  final bool promotions;

  /// Pause non-important notifications between [quietFromMinutes] and
  /// [quietToMinutes] (minutes after midnight; the range may cross midnight).
  final bool quietHoursEnabled;
  final int quietFromMinutes;
  final int quietToMinutes;

  NotificationSettings copyWith({
    bool? push,
    bool? email,
    bool? sms,
    bool? bookingConfirmations,
    bool? reviews,
    bool? promotions,
    bool? quietHoursEnabled,
    int? quietFromMinutes,
    int? quietToMinutes,
  }) => NotificationSettings(
    push: push ?? this.push,
    email: email ?? this.email,
    sms: sms ?? this.sms,
    bookingConfirmations: bookingConfirmations ?? this.bookingConfirmations,
    reviews: reviews ?? this.reviews,
    promotions: promotions ?? this.promotions,
    quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
    quietFromMinutes: quietFromMinutes ?? this.quietFromMinutes,
    quietToMinutes: quietToMinutes ?? this.quietToMinutes,
  );
}

/// Thrown with a message that is safe to show to the user.
class AccountException implements Exception {
  const AccountException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Account-level settings and actions for the signed-in designer.
/// Mock now, backend later.
abstract interface class AccountSettingsRepository {
  Future<NotificationSettings> loadNotificationSettings();

  Future<NotificationSettings> saveNotificationSettings(
    NotificationSettings settings,
  );

  /// Throws [AccountException] when the current password is wrong.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required bool signOutOtherDevices,
  });

  /// Schedules permanent deletion of the account (3-day grace period).
  /// Returns the confirmation message from the server.
  /// Throws [AccountException] on failure.
  Future<String> deleteAccount({required String password});

  /// Hides the store and pauses new bookings until the designer logs back
  /// in. Throws [AccountException] on failure.
  Future<void> deactivateAccount({
    required String reason,
    String password = '',
  });

  /// Asks for a copy of the account's data; returns the email it goes to.
  Future<String> requestDataExport();
}
