/// Appointment status (PRD §6.9).
enum BookingStatus {
  requested('Requested'),
  confirmed('Confirmed'),
  rescheduled('Rescheduled'),
  cancelled('Cancelled'),
  completed('Completed');

  const BookingStatus(this.label);

  final String label;

  /// Still ahead of the user (shown under "Upcoming Bookings").
  bool get isUpcoming =>
      this == requested || this == confirmed || this == rescheduled;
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
    this.canReschedule = true,
  });

  final String id;
  final String designerName;
  final List<String> specialties;

  /// Appointment slot from the backend; the card formats it for display.
  final DateTime startAt;
  final DateTime endAt;
  final String location;
  final BookingStatus status;

  /// Picture URL from the backend (mock data may use a bundled asset path).
  final String? thumbnailUrl;

  /// When false the card offers "Cancel" instead of "Reschedule".
  final bool canReschedule;

  Booking copyWith({BookingStatus? status}) => Booking(
    id: id,
    designerName: designerName,
    specialties: specialties,
    startAt: startAt,
    endAt: endAt,
    location: location,
    status: status ?? this.status,
    thumbnailUrl: thumbnailUrl,
    canReschedule: canReschedule,
  );
}
