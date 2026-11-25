import '../../../../core/utils/maps_launcher.dart';

/// Where a designer's studio / store is. Customers see the address on the
/// store page, distances are measured to [latitude]/[longitude], and Get
/// Directions opens Google Maps there.
class StoreLocation {
  const StoreLocation({
    required this.storeName,
    required this.addressLine,
    required this.area,
    required this.city,
    this.landmark = '',
    this.pincode = '',
    this.latitude,
    this.longitude,
    this.placeName = '',
  });

  /// Shown as the place name in Maps (not editable here).
  final String storeName;

  /// Building, street, e.g. "12th Main Road, HAL 2nd Stage".
  final String addressLine;
  final String landmark;

  /// Locality shown under the store name, e.g. "Indiranagar".
  final String area;
  final String city;
  final String pincode;

  /// The pin. `null` until the designer uses "Use my current location".
  final double? latitude;
  final double? longitude;

  bool get hasPin => latitude != null && longitude != null;

  /// The phone's full place name for the pin, from "Use my current
  /// location": "Bandra West, Mumbai, Maharashtra 400050, India". Sent as
  /// `location` at designer sign-up; `''` when typed by hand.
  final String placeName;

  /// The one-line address customers see.
  String get fullAddress => [
    addressLine,
    landmark.isEmpty ? '' : 'Near $landmark',
    area,
    [city, pincode].where((s) => s.isNotEmpty).join(' - '),
  ].where((s) => s.trim().isNotEmpty).join(', ');

  MapPlace get place => MapPlace(
    name: storeName,
    address: fullAddress,
    latitude: latitude,
    longitude: longitude,
  );

  StoreLocation copyWith({
    String? addressLine,
    String? landmark,
    String? area,
    String? city,
    String? pincode,
    double? latitude,
    double? longitude,
    String? placeName,
  }) => StoreLocation(
    storeName: storeName,
    addressLine: addressLine ?? this.addressLine,
    landmark: landmark ?? this.landmark,
    area: area ?? this.area,
    city: city ?? this.city,
    pincode: pincode ?? this.pincode,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    placeName: placeName ?? this.placeName,
  );
}

/// A user-safe message (shown on the form).
class StoreLocationException implements Exception {
  const StoreLocationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The signed-in designer's store location (`GET/PUT /designer/store/location`).
abstract interface class StoreLocationRepository {
  Future<StoreLocation> load();

  /// Saves and returns what the server stored.
  Future<StoreLocation> save(StoreLocation location);

  /// The phone's GPS position with the address it points at, to fill the
  /// form ("Use my current location"). Throws [StoreLocationException].
  Future<StoreLocation> detect(StoreLocation current);

  /// Coordinates of a typed place name (designer sign-up without GPS), so
  /// the pin is never empty. `null` when the place cannot be found.
  Future<({double latitude, double longitude})?> coordinatesOf(String place);
}
