import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../../../core/mock/mock_media.dart';
import '../domain/booking.dart';
import '../domain/booking_repository.dart';

/// Local fixtures with a fake delay. Toggle [simulateError] / [simulateEmpty]
/// to see the error and empty states.
class MockBookingRepository implements BookingRepository {
  const MockBookingRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  /// [days] from today at [hour], so upcoming bookings are always ahead and
  /// completed ones behind, whenever the app is opened.
  static DateTime _slot(int days, int hour) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + days, hour);
  }

  /// How many bookings the customer has.
  static int get bookingCount => _bookings.length;

  /// The bookings as stored (other mocks derive from them, e.g. coins).
  static List<Booking> get all => List.unmodifiable(_bookings);

  // Not const: slots are built with DateTime.
  static final _bookings = [
    Booking(
      id: 'b1',
      designerName: 'Anita Dongre',
      specialties: ['Indo-Western', 'Bridal', 'Custom Design'],
      startAt: _slot(3, 11),
      endAt: _slot(3, 12),
      location: 'Dhan Mill, New Delhi',
      status: BookingStatus.confirmed,
      thumbnailUrl: MockMedia.booking1,
      designerId: 'anita-dongre',
      serviceTitle: 'Bridal Lehenga Consultation',
      note: 'Looking for a pastel lehenga for a December wedding.',
      bookedAt: _slot(-2, 18),
      price: 15000,
      priceMax: 25000,
      designerPhone: '+91 98765 43210',
      designerEmail: 'studio@anitadongre.example',
    ),
    Booking(
      id: 'b2',
      designerName: 'Tarun Tahiliani',
      specialties: ['Bridal', 'Couture', 'Festive Wear'],
      startAt: _slot(8, 15),
      endAt: _slot(8, 16),
      location: 'Mumbai, India',
      status: BookingStatus.confirmed,
      thumbnailUrl: MockMedia.booking2,
      designerId: 'tarun-tahiliani',
      serviceTitle: 'Couture Fitting',
      bookedAt: _slot(-5, 11),
      price: 25000,
      priceMax: 40000,
      designerPhone: '+91 98200 11223',
    ),
    Booking(
      id: 'b3',
      designerName: 'Sabyasachi',
      specialties: ['Bridal', 'Custom Design', 'Saree'],
      startAt: _slot(-21, 14),
      endAt: _slot(-21, 15),
      location: 'Bangalore, India',
      status: BookingStatus.completed,
      thumbnailUrl: MockMedia.booking3,
      serviceTitle: 'Custom Saree Draping',
      address: 'Lavelle Road, Bangalore - 560001',
      bookedAt: _slot(-30, 10),
      price: 8000,
      priceMax: 13000,
      note: 'Silk saree for a family function.',
    ),
  ];

  @override
  Future<List<Booking>> loadBookings() async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    if (simulateEmpty) return const [];
    return _bookings;
  }

  @override
  Future<Booking?> loadBooking(String id) async {
    await fakeDelay(300);
    if (simulateError) throw Exception('Mock error');
    final b = _bookings.where((b) => b.id == id).firstOrNull;
    if (b == null) return null;
    // Address and pin come from the store, so a moved store is followed.
    final d = b.designerId == null ? null : MockBackend.designer(b.designerId!);
    if (d == null) return b;
    return Booking(
      id: b.id,
      designerName: b.designerName,
      specialties: b.specialties,
      startAt: b.startAt,
      endAt: b.endAt,
      location: b.location,
      status: b.status,
      thumbnailUrl: b.thumbnailUrl,
      designerId: b.designerId,
      serviceTitle: b.serviceTitle,
      address: d.address,
      latitude: d.latitude,
      longitude: d.longitude,
      designerPhone: b.designerPhone,
      designerEmail: b.designerEmail,
      // What the store has set today on Edit Profile.
      assistantPhone: MockBackend.assistantPhoneOf(d.id),
      note: b.note,
      bookedAt: b.bookedAt,
      price: b.price,
      priceMax: b.priceMax,
    );
  }
}
