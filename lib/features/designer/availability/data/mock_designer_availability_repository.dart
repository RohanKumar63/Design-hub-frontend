import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../domain/availability.dart';

/// The signed-in designer's schedule, read and saved in [MockBackend], so
/// the slots customers see when booking follow it at once.
class MockDesignerAvailabilityRepository
    implements DesignerAvailabilityRepository {
  const MockDesignerAvailabilityRepository({this.simulateError = false});

  final bool simulateError;

  /// A designer without a schedule yet starts closed, accepting bookings.
  MockSchedule get _schedule => MockBackend.schedules.putIfAbsent(
    MockBackend.currentDesignerId,
    () => MockSchedule(
      accepting: true,
      open: {},
      slots: {},
      advanceNoticeHours: 12,
      urgentBookings: false,
    ),
  );

  Future<void> _guard([int ms = 400]) async {
    await fakeDelay(ms);
    if (simulateError) throw Exception('Mock error');
  }

  DesignerAvailability _toDomain(MockSchedule s) => DesignerAvailability(
    acceptingBookings: s.accepting,
    days: {
      for (var day = 1; day <= 7; day++)
        day: DaySchedule(
          isOpen: s.open.contains(day),
          slots: [
            for (final w in s.slots[day] ?? const <MockSlot>[])
              TimeWindow(
                id: w.id,
                start: w.start,
                end: w.end,
                capacity: w.capacity,
              ),
          ]..sort((a, b) => a.start.compareTo(b.start)),
        ),
    },
    rules: BookingRules(
      advanceNoticeHours: s.advanceNoticeHours,
      urgentBookings: s.urgentBookings,
    ),
  );

  static UnavailableBlock _block(MockBlock b) => UnavailableBlock(
    id: b.id,
    date: b.date,
    start: b.start,
    end: b.end,
    reason: UnavailableReason.values.firstWhere(
      (r) => r.name == b.reason,
      orElse: () => UnavailableReason.other,
    ),
    note: b.note,
  );

  @override
  Future<DesignerAvailability> loadAvailability() async {
    await _guard();
    return _toDomain(_schedule);
  }

  @override
  Future<DesignerAvailability> saveAvailability(
    DesignerAvailability value,
  ) async {
    await _guard(600);
    _check(value);
    final s = _schedule;
    final designerId = MockBackend.currentDesignerId;
    s
      ..accepting = value.acceptingBookings
      ..open = {
        for (final MapEntry(key: day, value: d) in value.days.entries)
          if (d.isOpen) day,
      }
      ..slots = {
        for (final MapEntry(key: day, value: d) in value.days.entries)
          day: [
            for (final w in d.slots)
              MockSlot(
                w.id.isEmpty ? MockBackend.newId(designerId, 'slot') : w.id,
                w.start,
                w.end,
                w.capacity,
              ),
          ],
      }
      ..advanceNoticeHours = value.rules.advanceNoticeHours
      ..urgentBookings = value.rules.urgentBookings;
    return _toDomain(s);
  }

  @override
  Future<List<UnavailableBlock>> loadBlocks() async {
    await _guard(300);
    return [for (final b in _schedule.blocks) _block(b)]
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  @override
  Future<List<UnavailableBlock>> addBlocks(UnavailableDraft draft) async {
    await _guard(600);
    if (draft.dates.isEmpty) throw ArgumentError('Pick at least one date');
    final custom = draft.start != null || draft.end != null;
    if (custom &&
        (draft.start == null ||
            draft.end == null ||
            draft.end! <= draft.start!)) {
      throw ArgumentError('End time must be after start time');
    }
    if (draft.note.length > maxUnavailableNote) {
      throw ArgumentError('Note too long');
    }
    final designerId = MockBackend.currentDesignerId;
    final added = [
      for (final date in draft.dates)
        MockBlock(
          id: MockBackend.newId(designerId, 'block'),
          date: dateOnly(date),
          start: draft.start,
          end: draft.end,
          reason: draft.reason.name,
          note: draft.note.trim(),
        ),
    ];
    _schedule.blocks.addAll(added);
    return added.map(_block).toList();
  }

  @override
  Future<void> removeBlock(String id) async {
    await _guard(300);
    _schedule.blocks.removeWhere((b) => b.id == id);
  }

  /// What the server refuses.
  static void _check(DesignerAvailability value) {
    for (final day in value.days.values) {
      final slots = day.slots;
      for (var i = 0; i < slots.length; i++) {
        final s = slots[i];
        if (s.end - s.start < minSlotMinutes ||
            s.capacity < minSlotCapacity ||
            s.capacity > maxSlotCapacity) {
          throw ArgumentError('Invalid slot');
        }
        for (var j = i + 1; j < slots.length; j++) {
          if (s.overlaps(slots[j])) throw ArgumentError('Slots overlap');
        }
      }
    }
  }
}
