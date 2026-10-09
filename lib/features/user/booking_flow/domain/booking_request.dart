import '../../designer_profile/domain/designer_profile.dart';

/// A bookable time window, as offsets from midnight.
class AppointmentSlot {
  const AppointmentSlot({required this.start, required this.end});

  final Duration start;
  final Duration end;

  @override
  bool operator ==(Object other) =>
      other is AppointmentSlot && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

/// What the user picked on the Book Appointment page; handed to the
/// confirmation page.
class BookingRequest {
  const BookingRequest({
    required this.designer,
    required this.service,
    required this.date,
    required this.slot,
    this.note = '',
  });

  final DesignerProfile designer;
  final DesignerService? service;
  final DateTime date;
  final AppointmentSlot slot;

  /// Optional "special request" text; empty when the user left it blank.
  final String note;
}
