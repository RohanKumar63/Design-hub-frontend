import '../../../../core/location/device_location.dart';
import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../../../core/session/session.dart';
import '../domain/store_location.dart';

/// Reads and writes the signed-in designer's row in [MockBackend], so the
/// customer store page, distances, search and Get Directions use the saved
/// location at once. The form fields are kept here as saved (the mock store
/// row has one address string).
class MockStoreLocationRepository implements StoreLocationRepository {
  const MockStoreLocationRepository({this.simulateError = false});

  final bool simulateError;

  static final Map<String, StoreLocation> _saved = {};

  /// For tests.
  static void reset() => _saved.clear();

  static final _pincode = RegExp(r'\b(\d{6})\b');

  MockDesigner? get _designer =>
      MockBackend.designer(MockBackend.currentDesignerId) ??
      MockBackend.designers.firstOrNull;

  /// Key for the saved location: the store, or the signed-in account.
  String get _key => _designer?.id ?? Session.user?.id ?? 'me';

  /// What this designer saved on this phone (this run), or `null`.
  StoreLocation? get savedOnPhone => _saved[_key];

  @override
  Future<StoreLocation> load() async {
    await fakeDelay(300);
    if (simulateError) throw const StoreLocationException('Could not load.');
    final saved = _saved[_key];
    if (saved != null) return saved;
    final d = _designer;
    if (d == null) {
      return const StoreLocation(
        storeName: '',
        addressLine: '',
        area: '',
        city: '',
      );
    }
    // First visit: split the store's one-line address into the form, e.g.
    // "12th Main Road, Indiranagar, Bangalore - 560038".
    final pin = _pincode.firstMatch(d.address)?.group(1) ?? '';
    final area = d.area.split(',').first.trim();
    final line = d.address
        .replaceAll(pin, '')
        .split(RegExp(r'[,-]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty && s != area && s != d.city)
        .join(', ');
    return StoreLocation(
      storeName: d.name,
      addressLine: line,
      area: area,
      city: d.city,
      pincode: pin,
      latitude: d.latitude,
      longitude: d.longitude,
    );
  }

  @override
  Future<StoreLocation> save(StoreLocation location) async {
    await fakeDelay(500);
    if (simulateError) {
      throw const StoreLocationException('Could not save. Try again.');
    }
    validate(location);
    _saved[_key] = location;
    final d = _designer;
    if (d == null) return location;
    MockBackend.updateDesigner(
      d.id,
      address: location.fullAddress,
      area: '${location.area}, ${location.city}',
      city: location.city,
      latitude: location.latitude,
      longitude: location.longitude,
    );
    return location;
  }

  /// The form's rules (the API repository checks them before sending).
  /// Throws [StoreLocationException].
  static void validate(StoreLocation location) {
    if (location.addressLine.trim().isEmpty ||
        location.area.trim().isEmpty ||
        location.city.trim().isEmpty) {
      throw const StoreLocationException(
        'Add the address, area and city so clients can find you.',
      );
    }
    if (location.pincode.isNotEmpty &&
        !RegExp(r'^\d{6}$').hasMatch(location.pincode)) {
      throw const StoreLocationException('Pincode must be 6 digits.');
    }
  }

  @override
  Future<({double latitude, double longitude})?> coordinatesOf(String place) =>
      DeviceLocation.instance.coordinatesOf(place);

  @override
  Future<StoreLocation> detect(StoreLocation current) async {
    try {
      final place = await DeviceLocation.instance.current();
      // "Indiranagar, Bangalore, Karnataka 560038"
      final parts = place.address
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      final pin = _pincode.firstMatch(place.address)?.group(1) ?? '';
      return current.copyWith(
        area: parts.isEmpty ? current.area : parts.first,
        city: place.city.isEmpty ? current.city : _appCity(place.city),
        pincode: pin.isEmpty ? current.pincode : pin,
        latitude: place.latitude,
        longitude: place.longitude,
        placeName: [
          place.address,
          place.country,
        ].where((s) => s.trim().isNotEmpty).join(', '),
      );
    } on LocationException catch (e) {
      throw StoreLocationException(e.message);
    }
  }

  /// OS city names → the app's ("Bengaluru" → "Bangalore").
  static String _appCity(String city) => switch (city.toLowerCase()) {
    'bengaluru' => 'Bangalore',
    'bombay' => 'Mumbai',
    'gurugram' => 'Gurgaon',
    _ => city,
  };
}
