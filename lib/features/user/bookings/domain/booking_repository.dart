import 'booking.dart';

/// Source of the user's bookings. The mock is swapped for a real data source
/// later without touching the screens.
abstract interface class BookingRepository {
  Future<List<Booking>> loadBookings();
}
