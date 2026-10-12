import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../domain/designer_booking.dart';
import '../domain/designer_booking_repository.dart';

/// Local fixtures with a fake delay. Toggle [simulateError] / [simulateEmpty]
/// to see the error and empty states.
class MockDesignerBookingRepository implements DesignerBookingRepository {
  const MockDesignerBookingRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  /// "Today" for the sample bookings. They were written around 21 Sep 2025
  /// and are moved so that day is today: upcoming bookings stay ahead and
  /// past ones behind, whenever the app is opened. Tests pin it (set it
  /// before the first booking is read).
  static DateTime Function() clock = DateTime.now;

  static final int _shiftDays = () {
    final now = clock();
    return DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(2025, 9, 21)).inDays;
  }();

  static DateTime _at(int m, int d, int h, [int min = 0]) =>
      DateTime(2025, m, d + _shiftDays, h, min);

  /// Studio visits happen at the signed-in designer's store.
  static final _store = MockBackend.designer(MockBackend.signedInDesignerId)!;
  static final _studio = _store.address;
  static final _city = _store.city.split(',').first;

  /// Shared with the dashboard mock so both pages show the same bookings.
  static final List<DesignerBooking> fixtures = [
    DesignerBooking(
      id: 'db1',
      serviceName: 'Bridal Lehenga Consultation',
      clientName: 'Priya Sharma',
      startAt: _at(9, 22, 11),
      endAt: _at(9, 22, 12),
      mode: BookingMode.studioVisit,
      status: DesignerBookingStatus.confirmed,
      bookedAt: _at(9, 20, 10),
      thumbnailUrl: 'assets/mock/client_booking_1.jpg',
      clientAvatarUrl: 'assets/mock/client_avatar_1.jpg',
      clientEmail: 'priya.sharma@example.com',
      clientPhone: '+91 98765 43210',
      isReturningClient: true,
      city: _city,
      address: _studio,
      specialRequests:
          "I'm looking for a traditional red bridal lehenga with modern "
          'touch. Please share some options during the consultation.',
      peopleCount: 2,
      occasion: 'Wedding',
    ),
    DesignerBooking(
      id: 'db2',
      serviceName: 'Saree Blouse Design',
      clientName: 'Neha Verma',
      startAt: _at(9, 24, 13, 30),
      endAt: _at(9, 24, 14, 30),
      mode: BookingMode.studioVisit,
      status: DesignerBookingStatus.confirmed,
      bookedAt: _at(9, 19, 18),
      thumbnailUrl: 'assets/mock/client_booking_2.jpg',
      clientEmail: 'neha.verma@example.com',
      clientPhone: '+91 91234 56780',
      city: _city,
      address: _studio,
      peopleCount: 1,
      occasion: 'Festive',
    ),
    DesignerBooking(
      id: 'db3',
      serviceName: 'Custom Gown Design',
      clientName: 'Anjali Verma',
      startAt: _at(9, 25, 14),
      endAt: _at(9, 25, 15),
      mode: BookingMode.online,
      status: DesignerBookingStatus.confirmed,
      bookedAt: _at(9, 18, 12),
      thumbnailUrl: 'assets/mock/client_booking_3.jpg',
      clientEmail: 'anjali.v@example.com',
      peopleCount: 1,
      occasion: 'Reception',
    ),
    DesignerBooking(
      id: 'db4',
      serviceName: 'Evening Gown Custom Design',
      clientName: 'Sneha Kapoor',
      startAt: _at(9, 26, 16),
      endAt: _at(9, 26, 17),
      mode: BookingMode.studioVisit,
      status: DesignerBookingStatus.confirmed,
      bookedAt: _at(9, 21, 9),
      thumbnailUrl: 'assets/mock/client_booking_4.jpg',
      clientPhone: '+91 99887 76655',
      isReturningClient: true,
      city: _city,
      address: _studio,
    ),
    DesignerBooking(
      id: 'db5',
      serviceName: 'Bridal Blouse Fitting',
      clientName: 'Ananya Singh',
      startAt: _at(9, 28, 11),
      endAt: _at(9, 28, 12),
      mode: BookingMode.studioVisit,
      status: DesignerBookingStatus.confirmed,
      bookedAt: _at(9, 21, 16),
      thumbnailUrl: 'assets/mock/client_booking_5.jpg',
      clientEmail: 'ananya.singh@example.com',
      clientPhone: '+91 90000 11122',
      city: _city,
      address: _studio,
      peopleCount: 3,
      occasion: 'Wedding',
    ),
    DesignerBooking(
      id: 'db6',
      serviceName: 'Engagement Outfit Consultation',
      clientName: 'Kavya Mehta',
      startAt: _at(9, 30, 14),
      endAt: _at(9, 30, 15),
      mode: BookingMode.online,
      status: DesignerBookingStatus.confirmed,
      bookedAt: _at(9, 22, 20),
      thumbnailUrl: 'assets/mock/client_booking_6.jpg',
      clientEmail: 'kavya.mehta@example.com',
      occasion: 'Engagement',
    ),
    DesignerBooking(
      id: 'db7',
      serviceName: 'Saree Styling Session',
      clientName: 'Neha Singh',
      startAt: _at(9, 18, 16),
      endAt: _at(9, 18, 17),
      mode: BookingMode.studioVisit,
      status: DesignerBookingStatus.completed,
      bookedAt: _at(9, 12, 11),
      thumbnailUrl: 'assets/mock/client_booking_7.jpg',
      clientPhone: '+91 98111 22233',
      city: _city,
      address: _studio,
      peopleCount: 1,
    ),
    DesignerBooking(
      id: 'db8',
      serviceName: 'Lehenga Fitting',
      clientName: 'Kavya Tiwari',
      startAt: _at(9, 12, 12),
      endAt: _at(9, 12, 13),
      mode: BookingMode.studioVisit,
      status: DesignerBookingStatus.cancelled,
      bookedAt: _at(9, 5, 15),
      thumbnailUrl: 'assets/mock/client_booking_8.jpg',
      city: _city,
      address: _studio,
    ),
    DesignerBooking(
      id: 'db9',
      serviceName: 'Reception Outfit Consultation',
      clientName: 'Sneha Patel',
      startAt: _at(9, 5, 15),
      endAt: _at(9, 5, 16),
      mode: BookingMode.online,
      status: DesignerBookingStatus.completed,
      bookedAt: _at(8, 30, 13),
      thumbnailUrl: 'assets/mock/client_booking_9.jpg',
      clientEmail: 'sneha.patel@example.com',
      isReturningClient: true,
      occasion: 'Reception',
    ),
    DesignerBooking(
      id: 'db10',
      serviceName: 'Bridal Lehenga Consultation',
      clientName: 'Riya Malhotra',
      startAt: _at(9, 1, 11),
      endAt: _at(9, 1, 12, 30),
      mode: BookingMode.studioVisit,
      status: DesignerBookingStatus.completed,
      bookedAt: _at(8, 25, 17),
      thumbnailUrl: 'assets/mock/client_booking_10.jpg',
      city: _city,
      address: _studio,
      peopleCount: 2,
      occasion: 'Wedding',
    ),
  ];

  Future<void> _guard() async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
  }

  @override
  Future<List<DesignerBooking>> loadBookings() async {
    await _guard();
    if (simulateEmpty) return const [];
    return [...fixtures]..sort((a, b) => b.startAt.compareTo(a.startAt));
  }

  @override
  Future<BookingStats> loadStats() async {
    await _guard();
    final items = simulateEmpty ? const <DesignerBooking>[] : fixtures;
    int count(DesignerBookingStatus s) =>
        items.where((b) => b.status == s).length;
    return BookingStats(
      total: items.length,
      upcoming: count(DesignerBookingStatus.confirmed),
      completed: count(DesignerBookingStatus.completed),
      cancelled: count(DesignerBookingStatus.cancelled),
    );
  }

  @override
  Future<DesignerBooking?> loadBooking(String id) async {
    await _guard();
    for (final b in fixtures) {
      if (b.id == id) return b;
    }
    return null;
  }
}
