/// A device that is (or was recently) signed in to this account.
class LoginSession {
  const LoginSession({
    required this.id,
    required this.device,
    required this.place,
    required this.lastActive,
    this.isCurrent = false,
    this.isPhone = true,
  });

  final String id;

  /// "Pixel 8 · Android app", "Chrome on Windows".
  final String device;

  /// Approximate place from the IP, e.g. "Bangalore, India".
  final String place;
  final DateTime lastActive;

  /// This phone (cannot be signed out from here).
  final bool isCurrent;
  final bool isPhone;
}

/// What the customer allows the app to do with their data.
class PrivacySettings {
  const PrivacySettings({
    required this.personalizedRecommendations,
    required this.shareUsageData,
    required this.showProfileToDesigners,
  });

  final bool personalizedRecommendations;
  final bool shareUsageData;

  /// Designers you book can see your name and photo.
  final bool showProfileToDesigners;

  PrivacySettings copyWith({
    bool? personalizedRecommendations,
    bool? shareUsageData,
    bool? showProfileToDesigners,
  }) => PrivacySettings(
    personalizedRecommendations:
        personalizedRecommendations ?? this.personalizedRecommendations,
    shareUsageData: shareUsageData ?? this.shareUsageData,
    showProfileToDesigners:
        showProfileToDesigners ?? this.showProfileToDesigners,
  );
}

/// A requested copy of the account's data (sent by email when ready).
class DataExport {
  const DataExport({required this.requestedAt, required this.email});

  final DateTime requestedAt;
  final String email;
}
