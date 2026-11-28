import '../../../../core/media/media_picker.dart';
import 'account_security.dart';

export 'account_security.dart';

/// Thrown with a message that is safe to show to the user.
class AccountException implements Exception {
  const AccountException(this.message);

  final String message;

  @override
  String toString() => message;
}

// ---- Edit Profile (Figma 788:22080) ----

enum Gender {
  male('Male'),
  female('Female'),
  other('Other'),
  preferNot('Prefer not to say');

  const Gender(this.label);

  final String label;
}

/// Styles a customer picks in Profile Setup (backend `FashionInterest`).
enum FashionInterest {
  ethnicWear('Ethnic Wear'),
  westernWear('Western Wear'),
  indoWestern('Indo-Western'),
  bridalWear('Bridal Wear'),
  customDesign('Custom Design');

  const FashionInterest(this.label);

  final String label;
}

/// Shown when the server refuses a profile save without fashion interests
/// (it asks for 1–6 on every save, though setup lets the customer skip).
const interestsNeededMessage =
    'Pick at least one fashion interest to save your profile.';

/// The signed-in customer's personal details.
class UserDetails {
  const UserDetails({
    required this.fullName,
    required this.email,
    required this.city,
    this.phone = '',
    this.dateOfBirth,
    this.gender,
    this.avatarUrl,
    this.interests = const {},
  });

  /// Fashion interests (optional at setup; editable on Edit Profile).
  final Set<FashionInterest> interests;

  final String fullName;
  final String email;
  final String phone;
  final DateTime? dateOfBirth;
  final Gender? gender;

  /// City name only, e.g. "Bangalore".
  final String city;
  final String? avatarUrl;

  /// Share of the details that are filled (0–1), for "Complete your
  /// profile".
  double get completion {
    final filled = [
      fullName.trim().isNotEmpty,
      email.trim().isNotEmpty,
      phone.trim().isNotEmpty,
      dateOfBirth != null,
      gender != null,
      city.trim().isNotEmpty,
    ].where((f) => f).length;
    return filled / 6;
  }
}

// ---- Location Preferences (Figma 788:21195) ----

/// Where the device is, used to show nearby designers.
class CurrentLocation {
  const CurrentLocation({
    required this.enabled,
    this.address = '',
    this.city = '',
  });

  /// Location access is on for the app.
  final bool enabled;

  /// "Indiranagar, Bengaluru, Karnataka 560038"; empty until detected.
  final String address;

  /// City used for discovery, e.g. "Bangalore".
  final String city;

  /// The customer has picked where to browse (live location or a city).
  /// `false` on a new account: Home asks once with the location popup.
  bool get isSet => enabled || city.isNotEmpty;
}

class LocationPreferences {
  const LocationPreferences({required this.current});

  final CurrentLocation current;
}

// ---- Notification Settings (Figma 788:22455) ----

/// One switch. The titles are fixed app copy; the on/off values come from
/// the backend keyed by [name].
enum NotificationSetting {
  bookingConfirmations(
    'Booking Confirmations',
    'Get notified when your booking is confirmed.',
  ),
  appointmentReminders(
    'Appointment Reminders',
    'Receive reminders before your appointment.',
  ),
  bookingUpdates(
    'Booking Updates',
    'Get notified when a designer updates your booking.',
  ),
  newCollections(
    'New Collections',
    'Get notified about new collections from designers.',
  ),
  designerUpdates(
    'Designer Updates',
    'Receive updates from designers you follow.',
  ),
  appUpdates('App Updates', 'Get notified about new app features and updates.'),
  securityAlerts(
    'Security Alerts',
    'Get alerts about suspicious activity on your account.',
  );

  const NotificationSetting(this.title, this.subtitle);

  final String title;
  final String subtitle;
}

class NotificationPreferences {
  const NotificationPreferences({required this.allowAll, required this.off});

  /// Master switch ("Allow Notifications").
  final bool allowAll;

  /// Settings the user switched off (kept while [allowAll] is off, so
  /// turning it back on restores their choices).
  final Set<NotificationSetting> off;

  bool isOn(NotificationSetting s) => !off.contains(s);

  NotificationPreferences copyWith({
    bool? allowAll,
    Set<NotificationSetting>? off,
  }) => NotificationPreferences(
    allowAll: allowAll ?? this.allowAll,
    off: off ?? this.off,
  );
}

// ---- Help & Support (Figma 788:21688) ----

class HelpFaq {
  const HelpFaq({
    required this.id,
    required this.question,
    required this.answer,
    this.icon,
  });

  final String id;
  final String question;
  final String answer;

  /// Backend icon name; unknown or `null` shows a default icon.
  final String? icon;
}

/// Admin-managed help content.
class HelpContent {
  const HelpContent({
    required this.faqs,
    required this.email,
    required this.phone,
    required this.hours,
  });

  /// Most useful first; the page shows the first [featuredFaqCount].
  final List<HelpFaq> faqs;
  final String email;
  final String phone;

  /// "10 AM - 7 PM"
  final String hours;
}

const featuredFaqCount = 6;
const maxFeedbackLength = 500;
const minPasswordLength = 8;

/// The signed-in customer's account: details, location, notifications,
/// help and security (`/me/...`). Mock now, backend later.
abstract interface class UserAccountRepository {
  Future<UserDetails> loadDetails();

  /// Saves the details; [newAvatar] is uploaded when given. Throws
  /// [AccountException] when the backend refuses (e.g. email taken).
  Future<UserDetails> saveDetails(
    UserDetails details, {
    PickedImage? newAvatar,
  });

  /// Cities the customer can pick. Empty [query]: the popular ones;
  /// otherwise every city whose name (or alias) matches what was typed,
  /// searched on the server (it knows ~1,400 cities).
  Future<List<String>> loadCities({String query = ''});

  /// Profile Setup (after sign-up): gender, city and the styles they like.
  /// Throws [AccountException] when the backend refuses.
  Future<void> saveSetup({
    Gender? gender,
    required String city,
    required Set<FashionInterest> interests,
  });

  Future<LocationPreferences> loadLocation();

  /// Reads the device location (asks for access if needed) and makes it the
  /// current location. Throws [AccountException] when access is denied.
  Future<CurrentLocation> useCurrentLocation();

  /// Quietly re-reads the device location when location is on, so the app
  /// opens on where the customer is now. Never throws and never sends the
  /// customer to settings; on failure the last known place stays.
  Future<void> syncLocation();

  /// Turns location-based discovery on or off for the app.
  Future<CurrentLocation> setLocationEnabled({required bool enabled});

  /// Browse designers in [city] instead of around the phone (the location
  /// popup's city list or search). Live location turns off; distances are
  /// measured from the city centre. Not an address: nothing is delivered.
  Future<CurrentLocation> browseCity(String city);

  Future<NotificationPreferences> loadNotifications();
  Future<void> saveNotifications(NotificationPreferences value);

  Future<HelpContent> loadHelp();
  Future<void> sendFeedback(String message);

  /// Throws [AccountException] when [current] is wrong.
  Future<void> changePassword({required String current, required String next});

  /// Schedules permanent deletion of the account (3-day grace period).
  /// Returns the confirmation message from the server.
  /// Throws [AccountException] when [password] is missing/wrong or on error.
  Future<String> deleteAccount({required String password});

  // ---- Security ----

  /// Devices signed in to this account, newest first.
  Future<List<LoginSession>> loadSessions();

  /// Signs one device out; returns the remaining list.
  Future<List<LoginSession>> signOutSession(String id);

  /// Signs every device except this one out.
  Future<List<LoginSession>> signOutOtherSessions();

  // ---- Privacy ----

  Future<PrivacySettings> loadPrivacy();
  Future<void> savePrivacy(PrivacySettings value);

  /// Asks for a copy of the account's data, emailed when ready.
  Future<DataExport> requestDataExport();
}
