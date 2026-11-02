import '../../../../core/location/device_location.dart';
import '../../../../core/media/media_picker.dart';
import '../../../../core/media/memory_images.dart';
import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_accounts.dart';
import '../../../../core/session/session.dart';
import '../domain/user_account.dart';

/// What the "server" keeps for one customer besides the session fields.
class _Record {
  _Record({
    this.phone = '',
    this.dateOfBirth,
    this.gender,
    required this.location,
    List<SavedAddress>? addresses,
    this.password,
  }) : addresses = addresses ?? [];

  String phone;
  DateTime? dateOfBirth;
  Gender? gender;
  Set<FashionInterest> interests = const {};
  CurrentLocation location;
  List<SavedAddress> addresses;
  NotificationPreferences notifications = const NotificationPreferences(
    allowAll: true,
    off: {},
  );

  /// `null` = any current password is accepted (accounts made by sign-up).
  String? password;

  List<LoginSession>? sessions;
  PrivacySettings privacy = const PrivacySettings(
    personalizedRecommendations: true,
    shareUsageData: false,
    showProfileToDesigners: true,
  );
}

/// In-memory account data per signed-in customer; name, email, city and
/// photo live in [Session] so every screen shows the same person. Changes
/// last until the app restarts ([reset] for tests).
/// [simulateError] makes every call fail; [denyLocation] refuses device
/// location. The position itself comes from [device] (`null` = the app-wide
/// [DeviceLocation.instance]: real GPS in the app, a fixed place in tests).
class MockUserAccountRepository implements UserAccountRepository {
  const MockUserAccountRepository({
    this.simulateError = false,
    this.denyLocation = false,
    this.device,
  });

  final bool simulateError;
  final bool denyLocation;
  final DeviceLocation? device;

  static final Map<String, _Record> _records = {};
  static int _nextId = 1;

  /// Feedback sent in this session (read by tests / a future admin mock).
  static final List<String> feedback = [];

  /// Forgets every change (tests).
  static void reset() {
    _records.clear();
    feedback.clear();
  }

  // Where the test customer was last located.
  static const _deviceAddress = 'Indiranagar, Bengaluru, Karnataka 560038';
  static const _deviceCity = 'Bangalore';

  static const _cities = [
    'Bangalore',
    'Mumbai',
    'Delhi',
    'Hyderabad',
    'Chennai',
    'Pune',
    'Kolkata',
    'Jaipur',
  ];

  Future<void> _guard([int ms = 400]) async {
    await fakeDelay(ms);
    if (simulateError) {
      throw const AccountException('Something went wrong. Please try again.');
    }
  }

  SignedInUser get _user => Session.user ?? MockAccounts.user.user;

  /// The test customer starts with a filled profile and two addresses, like
  /// the designs; a newly signed-up customer starts empty.
  _Record get _record => _records.putIfAbsent(_user.id, () {
    final isTestUser = _user.id == MockAccounts.user.user.id;
    if (!isTestUser) {
      return _Record(
        phone: _user.phone ?? '',
        location: const CurrentLocation(enabled: false),
      );
    }
    return _Record(
      phone: _user.phone ?? '',
      dateOfBirth: DateTime(2001, 3, 12),
      gender: Gender.male,
      password: MockAccounts.user.password,
      location: const CurrentLocation(
        enabled: true,
        address: _deviceAddress,
        city: _deviceCity,
      ),
      addresses: const [
        SavedAddress(
          id: 'addr-home',
          kind: AddressKind.home,
          address:
              '12 Lake View Road, Indiranagar,\nBengaluru, Karnataka 560038',
          isDefault: true,
        ),
        SavedAddress(
          id: 'addr-work',
          kind: AddressKind.work,
          address:
              '3rd Floor, Orion Business Park,\n'
              'MG Road, Bengaluru, Karnataka 560001',
        ),
      ],
    );
  });

  UserDetails _details() {
    final r = _record;
    final u = _user;
    return UserDetails(
      fullName: u.fullName,
      email: u.email,
      city: u.city,
      phone: r.phone,
      dateOfBirth: r.dateOfBirth,
      gender: r.gender,
      avatarUrl: u.avatarUrl,
    );
  }

  @override
  Future<UserDetails> loadDetails() async {
    await _guard();
    return _details();
  }

  @override
  Future<UserDetails> saveDetails(
    UserDetails details, {
    PickedImage? newAvatar,
  }) async {
    await _guard(600);
    final email = details.email.trim().toLowerCase();
    final taken = MockAccounts.byEmail(email);
    if (taken != null && taken.user.id != _user.id) {
      throw const AccountException('That email is already in use.');
    }
    final r = _record
      ..phone = details.phone.trim()
      ..dateOfBirth = details.dateOfBirth
      ..gender = details.gender;
    // Name, email, city and photo are what the rest of the app shows.
    Session.update(
      fullName: details.fullName.trim(),
      email: email,
      city: details.city,
      avatarUrl: newAvatar == null ? null : MemoryImages.put(newAvatar.bytes),
    );
    // Browsing elsewhere is a choice: keep discovery on the chosen city.
    if (r.location.city != details.city && !r.location.enabled) {
      r.location = CurrentLocation(enabled: false, city: details.city);
    }
    return _details();
  }

  @override
  Future<void> saveSetup({
    Gender? gender,
    required String city,
    required Set<FashionInterest> interests,
  }) async {
    await _guard();
    _record
      ..gender = gender ?? _record.gender
      ..interests = interests;
    Session.update(city: city);
  }

  @override
  Future<List<String>> loadCities() async {
    await _guard(150);
    return _cities;
  }

  @override
  Future<LocationPreferences> loadLocation() async {
    await _guard();
    final r = _record;
    return LocationPreferences(
      current: r.location,
      addresses: List.unmodifiable(r.addresses),
    );
  }

  @override
  Future<CurrentLocation> useCurrentLocation() async {
    await _guard(300);
    if (denyLocation) {
      throw const AccountException(
        'Location access is off. Turn it on in your phone settings.',
      );
    }
    final DevicePlace place;
    try {
      place = await (device ?? DeviceLocation.instance).current();
    } on LocationException catch (e) {
      throw AccountException(e.message);
    }
    return _apply(place);
  }

  @override
  Future<void> syncLocation() async {
    if (simulateError || denyLocation) return;
    if (Session.user == null || !_record.location.enabled) return;
    try {
      _apply(
        await (device ?? DeviceLocation.instance).current(openSettings: false),
      );
    } catch (_) {
      // Keep the last known place.
    }
  }

  /// Makes [place] the customer's current location: the city, country and
  /// position every screen reads from [Session].
  CurrentLocation _apply(DevicePlace place) {
    final city = _appCity(place.city);
    if (city.isEmpty) {
      throw const AccountException(
        'Could not tell which city you are in. Please try again.',
      );
    }
    Session.update(
      city: city,
      country: place.country.isEmpty ? null : place.country,
      latitude: place.latitude,
      longitude: place.longitude,
    );
    return _record.location = CurrentLocation(
      enabled: true,
      address: place.address.isEmpty ? city : place.address,
      city: city,
    );
  }

  /// The OS and the app name some cities differently ("Bengaluru" vs
  /// "Bangalore"); the server would match by coordinates instead.
  static String _appCity(String detected) {
    final name = detected.trim();
    const aliases = {
      'bengaluru': 'Bangalore',
      'new delhi': 'Delhi',
      'bombay': 'Mumbai',
      'calcutta': 'Kolkata',
      'madras': 'Chennai',
    };
    final key = name.toLowerCase();
    return aliases[key] ??
        _cities.where((c) => c.toLowerCase() == key).firstOrNull ??
        name;
  }

  @override
  Future<CurrentLocation> setLocationEnabled({required bool enabled}) async {
    if (enabled) return useCurrentLocation();
    await _guard(300);
    // Distances fall back to the centre of the chosen city.
    Session.clearPosition();
    return _record.location = CurrentLocation(
      enabled: false,
      city: _record.location.city,
    );
  }

  @override
  Future<List<SavedAddress>> saveAddress({
    String? id,
    required AddressKind kind,
    required String address,
    bool makeDefault = false,
  }) async {
    await _guard(500);
    final text = address.trim();
    if (text.isEmpty || text.length > maxAddressLength) {
      throw const AccountException('Enter a valid address.');
    }
    final r = _record;
    final list = [...r.addresses];
    final index = id == null ? -1 : list.indexWhere((a) => a.id == id);
    if (id != null && index < 0) {
      throw const AccountException('This address no longer exists.');
    }
    // The first address is the default; there is always exactly one.
    final isDefault =
        makeDefault || list.isEmpty || (index >= 0 && list[index].isDefault);
    final saved = SavedAddress(
      id: id ?? 'addr-${_nextId++}',
      kind: kind,
      address: text,
      isDefault: isDefault,
    );
    index < 0 ? list.add(saved) : list[index] = saved;
    r.addresses = [
      for (final a in list)
        isDefault && a.id != saved.id && a.isDefault
            ? SavedAddress(id: a.id, kind: a.kind, address: a.address)
            : a,
    ];
    return List.unmodifiable(r.addresses);
  }

  @override
  Future<List<SavedAddress>> deleteAddress(String id) async {
    await _guard(300);
    final r = _record;
    final removed = r.addresses.where((a) => a.id == id).firstOrNull;
    final list = r.addresses.where((a) => a.id != id).toList();
    // Deleting the default promotes the next one.
    if (removed?.isDefault == true && list.isNotEmpty) {
      final first = list.first;
      list[0] = SavedAddress(
        id: first.id,
        kind: first.kind,
        address: first.address,
        isDefault: true,
      );
    }
    r.addresses = list;
    return List.unmodifiable(list);
  }

  @override
  Future<NotificationPreferences> loadNotifications() async {
    await _guard();
    return _record.notifications;
  }

  @override
  Future<void> saveNotifications(NotificationPreferences value) async {
    await _guard(250);
    _record.notifications = value;
  }

  @override
  Future<HelpContent> loadHelp() async {
    await _guard();
    return const HelpContent(
      email: 'support@flaunze.in',
      phone: '+91 98765 43210',
      hours: '10 AM - 7 PM',
      faqs: [
        HelpFaq(
          id: 'book',
          icon: 'calendar',
          question: 'How do I book an appointment?',
          answer:
              "Open a designer's store and tap Book Appointment. Pick a "
              'collection, a date and one of the open time slots, then confirm. '
              'You will find the booking under the Bookings tab.',
        ),
        HelpFaq(
          id: 'home-visit',
          icon: 'store',
          question: 'Do designers come to my home?',
          answer:
              'Appointments take place at the designer\'s studio, or online '
              'when the designer offers it. Designers do not visit homes '
              'through Flaunze.',
        ),
        HelpFaq(
          id: 'location',
          icon: 'location',
          question: 'How is the designer’s location shown?',
          answer:
              'Each store page shows the studio address and how far it is '
              'from your current location. Nearby designers on Home are '
              'based on your current location, not your saved addresses.',
        ),
        HelpFaq(
          id: 'save',
          icon: 'star',
          question: 'How do I save a designer or outfit?',
          answer:
              'Tap the heart on a store page to add it to your wishlist, and '
              'the bookmark on a post to save it. Follow a designer to see '
              'their new posts in your feed.',
        ),
        HelpFaq(
          id: 'profile',
          icon: 'profile',
          question: 'How do I update my profile and saved addresses?',
          answer:
              'Go to Profile → Edit profile for your name, phone and city, '
              'and Profile → My Addresses for your saved addresses.',
        ),
        HelpFaq(
          id: 'payment',
          icon: 'payment',
          question: 'How do I pay for a booking?',
          answer:
              'You pay the designer directly at or after your appointment. '
              'The price shown on a collection is the starting price.',
        ),
        HelpFaq(
          id: 'account',
          icon: 'security',
          question: 'How do I change my password or delete my account?',
          answer:
              'Both are under Profile → Account Settings. Deleting your '
              'account removes your bookings and saved items permanently.',
        ),
      ],
    );
  }

  @override
  Future<void> sendFeedback(String message) async {
    await _guard(500);
    final text = message.trim();
    if (text.isEmpty || text.length > maxFeedbackLength) {
      throw const AccountException('Write your feedback first.');
    }
    feedback.add(text);
  }

  @override
  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    await _guard(600);
    final r = _record;
    if (r.password != null && r.password != current) {
      throw const AccountException('Your current password is incorrect.');
    }
    if (next.length < minPasswordLength) {
      throw const AccountException(
        'Use at least $minPasswordLength characters.',
      );
    }
    if (next == current) {
      throw const AccountException(
        'The new password must be different from the current one.',
      );
    }
    r.password = next;
  }

  // ---- Security ----

  List<LoginSession> _sessions() => _record.sessions ??= [
    LoginSession(
      id: 's-this',
      device: 'This phone · Flaunze app',
      place: '${_user.city}, India',
      lastActive: DateTime.now(),
      isCurrent: true,
    ),
    LoginSession(
      id: 's-web',
      device: 'Chrome on Windows',
      place: '${_user.city}, India',
      lastActive: DateTime.now().subtract(const Duration(hours: 5)),
      isPhone: false,
    ),
    LoginSession(
      id: 's-tab',
      device: 'iPad · Flaunze app',
      place: 'Mumbai, India',
      lastActive: DateTime.now().subtract(const Duration(days: 3)),
    ),
  ];

  @override
  Future<List<LoginSession>> loadSessions() async {
    await _guard(400);
    return List.of(_sessions());
  }

  @override
  Future<List<LoginSession>> signOutSession(String id) async {
    await _guard(400);
    _sessions().removeWhere((s) => s.id == id && !s.isCurrent);
    return List.of(_sessions());
  }

  @override
  Future<List<LoginSession>> signOutOtherSessions() async {
    await _guard(500);
    _sessions().removeWhere((s) => !s.isCurrent);
    return List.of(_sessions());
  }

  // ---- Privacy ----

  @override
  Future<PrivacySettings> loadPrivacy() async {
    await _guard(300);
    return _record.privacy;
  }

  @override
  Future<void> savePrivacy(PrivacySettings value) async {
    await _guard(300);
    _record.privacy = value;
  }

  @override
  Future<DataExport> requestDataExport() async {
    await _guard(600);
    return DataExport(requestedAt: DateTime.now(), email: _user.email);
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    await _guard(700);
    final r = _record;
    if (r.password != null && r.password != password) {
      throw const AccountException('That password is incorrect.');
    }
    _records.remove(_user.id);
  }
}
