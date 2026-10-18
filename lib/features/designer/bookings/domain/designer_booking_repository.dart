import 'designer_booking.dart';

/// The designer's client bookings. The mock is swapped for a real data
/// source later without touching the screens.
abstract interface class DesignerBookingRepository {
  /// All bookings, newest first.
  Future<List<DesignerBooking>> loadBookings();

  Future<BookingStats> loadStats();

  /// `null` when no booking has this id.
  Future<DesignerBooking?> loadBooking(String id);

  /// The designer's private notes on a booking ('' when none).
  Future<String> loadNotes(String bookingId);

  Future<void> saveNotes(String bookingId, String notes);

  /// Everything about one client: contact details and every booking with
  /// this designer. `null` when the client is unknown.
  Future<ClientProfile?> loadClient(String clientName);
}

/// A client as the designer sees them (Booking details → View Profile).
class ClientProfile {
  const ClientProfile({
    required this.name,
    required this.bookings,
    this.avatarUrl,
    this.email,
    this.phone,
    this.city,
  });

  final String name;
  final String? avatarUrl;
  final String? email;
  final String? phone;
  final String? city;

  /// Newest first.
  final List<DesignerBooking> bookings;

  int get completedCount =>
      bookings.where((b) => b.status == DesignerBookingStatus.completed).length;

  DateTime? get firstVisit => bookings.isEmpty ? null : bookings.last.startAt;
}
