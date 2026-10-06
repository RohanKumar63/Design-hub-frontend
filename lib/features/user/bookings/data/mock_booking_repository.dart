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

  static DateTime _slot(int y, int m, int d, int h) => DateTime(y, m, d, h);

  // Not const: slots are built with DateTime.
  static final _bookings = [
    Booking(
      id: 'b1',
      designerName: 'Anita Dongre',
      specialties: ['Indo-Western', 'Bridal', 'Custom Design'],
      startAt: _slot(2025, 9, 28, 11),
      endAt: _slot(2025, 9, 28, 12),
      location: 'Dhan Mill, New Delhi',
      status: BookingStatus.confirmed,
      thumbnailUrl: 'assets/images/booking_1.png',
    ),
    Booking(
      id: 'b2',
      designerName: 'Tarun Tahiliani',
      specialties: ['Bridal', 'Couture', 'Festive Wear'],
      startAt: _slot(2025, 10, 2, 15),
      endAt: _slot(2025, 10, 2, 16),
      location: 'Mumbai, India',
      status: BookingStatus.confirmed,
      thumbnailUrl: 'assets/images/booking_2.png',
      canReschedule: false,
    ),
    Booking(
      id: 'b3',
      designerName: 'Sabyasachi',
      specialties: ['Bridal', 'Custom Design', 'Saree'],
      startAt: _slot(2025, 8, 12, 14),
      endAt: _slot(2025, 8, 12, 15),
      location: 'Bangalore, India',
      status: BookingStatus.completed,
      thumbnailUrl: 'assets/images/booking_3.png',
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
