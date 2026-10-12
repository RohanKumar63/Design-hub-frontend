import '../../../../core/mock/fake_delay.dart';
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

  /// How many bookings the customer has (the Profile tile).
  static int get bookingCount => _bookings.length;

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
      thumbnailUrl: 'assets/mock/booking_1.png',
    ),
    Booking(
      id: 'b2',
      designerName: 'Tarun Tahiliani',
      specialties: ['Bridal', 'Couture', 'Festive Wear'],
      startAt: _slot(8, 15),
      endAt: _slot(8, 16),
      location: 'Mumbai, India',
      status: BookingStatus.confirmed,
      thumbnailUrl: 'assets/mock/booking_2.png',
      canReschedule: false,
    ),
    Booking(
      id: 'b3',
      designerName: 'Sabyasachi',
      specialties: ['Bridal', 'Custom Design', 'Saree'],
      startAt: _slot(-21, 14),
      endAt: _slot(-21, 15),
      location: 'Bangalore, India',
      status: BookingStatus.completed,
      thumbnailUrl: 'assets/mock/booking_3.png',
    ),
  ];

  @override
  Future<List<Booking>> loadBookings() async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    if (simulateEmpty) return const [];
    return _bookings;
  }
}
