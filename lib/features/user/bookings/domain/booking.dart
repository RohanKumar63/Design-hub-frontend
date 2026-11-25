import '../../../../core/utils/maps_launcher.dart';

/// Appointment status (PRD §6.9).
enum BookingStatus {
  requested('Requested'),
  confirmed('Confirmed'),
  completed('Completed');

  const BookingStatus(this.label);

  final String label;

  /// Still ahead of the user (shown under "Upcoming Bookings").
  bool get isUpcoming => this == requested || this == confirmed;
}

/// One appointment with a designer.
class Booking {
  const Booking({
    required this.id,
    required this.designerName,
    required this.specialties,
    required this.startAt,
    required this.endAt,
    required this.location,
    required this.status,
    required this.thumbnailUrl,
    this.designerId,
    this.serviceTitle,
    this.address,
    this.latitude,
    this.longitude,
    this.designerPhone,
    this.designerEmail,
    this.assistantPhone,
    this.note = '',
    this.bookedAt,
    this.price,
    this.priceMax,
  });

  final String id;
  final String designerName;
  final List<String> specialties;

  /// Appointment slot from the backend; the card formats it for display.
  final DateTime startAt;
  final DateTime endAt;

  /// Short place line on the card, e.g. "Indiranagar, Bangalore".
  final String location;
  final BookingStatus status;

  /// Picture URL from the backend (mock data may use a bundled asset path).
  final String? thumbnailUrl;

  /// Store to open from the details page; `null` when it is gone.
  final String? designerId;
  final String? serviceTitle;

  /// Full studio address and pin for Get Directions.
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? designerPhone;
  final String? designerEmail;

  /// The store's optional assistant number ("Store Assistance").
  final String? assistantPhone;

  /// What the customer wrote when booking.
  final String note;
  final DateTime? bookedAt;

  /// Quoted price range in rupees (from [price] up to [priceMax]).
  final num? price;
  final num? priceMax;

  /// Where Get Directions goes.
  MapPlace get place => MapPlace(
    name: designerName,
    address: address ?? location,
    latitude: latitude,
    longitude: longitude,
  );

  Booking copyWith({BookingStatus? status}) => Booking(
    id: id,
    designerName: designerName,
    specialties: specialties,
    startAt: startAt,
    endAt: endAt,
    location: location,
    status: status ?? this.status,
    thumbnailUrl: thumbnailUrl,
    designerId: designerId,
    serviceTitle: serviceTitle,
    address: address,
    latitude: latitude,
    longitude: longitude,
    designerPhone: designerPhone,
    designerEmail: designerEmail,
    assistantPhone: assistantPhone,
    note: note,
    bookedAt: bookedAt,
    price: price,
    priceMax: priceMax,
  );
}
