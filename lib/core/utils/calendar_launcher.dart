import 'package:add_2_calendar/add_2_calendar.dart';

/// An event to put in the phone's calendar.
class CalendarEntry {
  const CalendarEntry({
    required this.title,
    required this.start,
    required this.end,
    this.location = '',
    this.notes = '',
  });

  final String title;
  final DateTime start;
  final DateTime end;
  final String location;
  final String notes;
}

/// Opens the phone's calendar with a new event filled in; the user saves it
/// there. Behind an interface so screens can be tested without the plugin.
abstract interface class CalendarLauncher {
  /// Returns false when no calendar app could be opened.
  Future<bool> add(CalendarEntry entry);
}

class DeviceCalendarLauncher implements CalendarLauncher {
  const DeviceCalendarLauncher();

  @override
  Future<bool> add(CalendarEntry entry) async {
    try {
      return await Add2Calendar.addEvent2Cal(
        Event(
          title: entry.title,
          description: entry.notes.isEmpty ? null : entry.notes,
          location: entry.location.isEmpty ? null : entry.location,
          startDate: entry.start,
          endDate: entry.end,
        ),
      );
    } catch (_) {
      return false;
    }
  }
}
