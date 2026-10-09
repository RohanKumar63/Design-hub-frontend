import 'designer_booking.dart';

/// The designer's client bookings. The mock is swapped for a real data
/// source later without touching the screens.
abstract interface class DesignerBookingRepository {
  /// All bookings, newest first.
  Future<List<DesignerBooking>> loadBookings();

  Future<BookingStats> loadStats();

  /// `null` when no booking has this id.
  Future<DesignerBooking?> loadBooking(String id);
}
