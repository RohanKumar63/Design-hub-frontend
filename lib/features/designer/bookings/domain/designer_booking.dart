/// Where a booking takes place.
enum BookingMode {
  studioVisit('Studio Visit', 'Studio Visit (In-person)'),
  online('Online Consultation', 'Online Consultation');

  const BookingMode(this.label, this.detailLabel);

  /// Short text on list cards ("Studio Visit").
  final String label;

  /// Longer text on the details page ("Studio Visit (In-person)").
  final String detailLabel;
}

/// Booking status as the designer sees it.
enum DesignerBookingStatus {
  /// Accepted and still ahead; listed under "Upcoming".
  confirmed('Confirmed', 'Upcoming'),
  completed('Completed', 'Completed'),
  cancelled('Cancelled', 'Cancelled');

  const DesignerBookingStatus(this.label, this.listLabel);

  /// Details page badge ("Confirmed").
  final String label;

  /// History list badge / filter name ("Upcoming").
  final String listLabel;

  bool get isUpcoming => this == confirmed;
}

/// One client appointment with this designer.
class DesignerBooking {
  const DesignerBooking({
    required this.id,
    required this.serviceName,
    required this.clientName,
    required this.startAt,
    required this.endAt,
    required this.mode,
    required this.status,
    required this.bookedAt,
    this.thumbnailUrl,
    this.clientAvatarUrl,
    this.clientEmail,
    this.clientPhone,
    this.isReturningClient = false,
    this.city,
    this.address,
    this.specialRequests,
    this.peopleCount,
    this.occasion,
  });

  final String id;
  final String serviceName;
  final String clientName;

  /// Appointment slot from the backend; widgets format it via `Formatters`.
  final DateTime startAt;
  final DateTime endAt;
  final BookingMode mode;
  final DesignerBookingStatus status;
  final DateTime bookedAt;

  /// Reference picture for the booking (backend URL; mock uses assets).
  final String? thumbnailUrl;
  final String? clientAvatarUrl;
  final String? clientEmail;
  final String? clientPhone;
  final bool isReturningClient;

  /// Studio city for the list card ("Studio Visit, Gorakhpur").
  final String? city;

  /// Full studio address for the details page.
  final String? address;
  final String? specialRequests;
  final int? peopleCount;
  final String? occasion;

  /// One-line place for list cards.
  String get placeLabel => mode == BookingMode.studioVisit && city != null
      ? '${mode.label}, $city'
      : mode.label;
}

/// Totals shown in the "Total Bookings" panel. They come from the backend
/// separately because the list itself may be paged.
class BookingStats {
  const BookingStats({
    required this.total,
    required this.upcoming,
    required this.completed,
    required this.cancelled,
  });

  final int total;
  final int upcoming;
  final int completed;
  final int cancelled;
}
