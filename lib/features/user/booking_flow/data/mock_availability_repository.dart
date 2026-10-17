import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../domain/availability_repository.dart';
import '../domain/booking_request.dart';

/// One-hour appointment slots for a designer on a date.
///
/// A designer who has set up My Availability ([MockBackend.schedules]) is
/// bookable exactly as they configured it: only on open weekdays, inside
/// their time windows, not on blocked days/times, not when they stopped
/// accepting bookings, and not sooner than their advance notice (same-day
/// slots stay open when they allow urgent bookings). Other designers fall
/// back to their store opening hours, skipping 1–2 PM.
/// Toggle [simulateError] / [simulateEmpty] to see those states.
class MockAvailabilityRepository implements AvailabilityRepository {
  const MockAvailabilityRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
    this.now = DateTime.now,
  });

  final bool simulateError;
  final bool simulateEmpty;

  /// Clock (tests pass a fixed one).
  final DateTime Function() now;

  @override
  Future<List<AppointmentSlot>> loadSlots(
    String designerId,
    DateTime date,
  ) async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    if (simulateEmpty) return const [];
    final schedule = MockBackend.schedules[designerId];
    if (schedule != null) return _fromSchedule(schedule, date);

    final d = MockBackend.designer(designerId);
    final open = d?.opensHour;
    final close = d?.closesHour;
    if (open == null || close == null) return const [];
    return [
      for (var h = open; h < close; h++)
        if (h != 13)
          AppointmentSlot(
            start: Duration(hours: h),
            end: Duration(hours: h + 1),
          ),
    ];
  }

  List<AppointmentSlot> _fromSchedule(MockSchedule s, DateTime date) {
    if (!s.accepting || !s.open.contains(date.weekday)) return const [];
    final day = DateTime(date.year, date.month, date.day);
    final blocks = s.blocks.where((b) => b.date == day).toList();
    if (blocks.any((b) => b.fullDay)) return const [];

    final clock = now();
    final today = DateTime(clock.year, clock.month, clock.day);
    // Urgent bookings: same-day slots only need to be in the future.
    final earliest = s.urgentBookings && day == today
        ? clock
        : clock.add(Duration(hours: s.advanceNoticeHours));

    final windows = [...?s.slots[date.weekday]]
      ..sort((a, b) => a.start.compareTo(b.start));
    return [
      for (final w in windows)
        for (var m = w.start; m + 60 <= w.end; m += 60)
          if (!day.add(Duration(minutes: m)).isBefore(earliest) &&
              !blocks.any((b) => m < b.end! && b.start! < m + 60))
            AppointmentSlot(
              start: Duration(minutes: m),
              end: Duration(minutes: m + 60),
            ),
    ];
  }
}
