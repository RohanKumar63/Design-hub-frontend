import 'booking_request.dart';

/// Source of open appointment slots. The mock is swapped for the real API
/// later without touching the screen.
abstract interface class AvailabilityRepository {
  Future<List<AppointmentSlot>> loadSlots(String designerId, DateTime date);
}
