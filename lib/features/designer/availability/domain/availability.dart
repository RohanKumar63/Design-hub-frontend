/// One bookable time window of a working day.
class TimeWindow {
  const TimeWindow({
    required this.id,
    required this.start,
    required this.end,
    required this.capacity,
  });

  /// Empty for a window that is not saved yet.
  final String id;

  /// Minutes after midnight.
  final int start;
  final int end;

  /// Clients who can book this window ("Clients per slot").
  final int capacity;

  Duration get length => Duration(minutes: end - start);

  /// "Morning slot", "Afternoon slot" or "Evening slot", from the start.
  String get label => start < 12 * 60
      ? 'Morning slot'
      : start < 17 * 60
      ? 'Afternoon slot'
      : 'Evening slot';

  bool overlaps(TimeWindow other) => start < other.end && other.start < end;

  TimeWindow copyWith({int? start, int? end, int? capacity}) => TimeWindow(
    id: id,
    start: start ?? this.start,
    end: end ?? this.end,
    capacity: capacity ?? this.capacity,
  );
}

/// Limits the form and the server share.
const minSlotCapacity = 1;
const maxSlotCapacity = 20;
const minSlotMinutes = 30;

/// Working hours of one weekday. [slots] are kept while the day is off, so
/// switching it back on restores them.
class DaySchedule {
  const DaySchedule({required this.isOpen, required this.slots});

  final bool isOpen;

  /// Sorted by start time.
  final List<TimeWindow> slots;

  /// Slots clients can actually book on this day.
  List<TimeWindow> get bookable => isOpen ? slots : const [];
  int get clientSpots => bookable.fold(0, (n, s) => n + s.capacity);

  DaySchedule copyWith({bool? isOpen, List<TimeWindow>? slots}) => DaySchedule(
    isOpen: isOpen ?? this.isOpen,
    slots: slots == null
        ? this.slots
        : ([...slots]..sort((a, b) => a.start.compareTo(b.start))),
  );
}

/// "Booking rules" card.
/// All times are India Standard Time: the app serves Indian designers and
/// clients, so there is no time-zone setting.
class BookingRules {
  const BookingRules({
    required this.advanceNoticeHours,
    required this.urgentBookings,
  });

  /// Choices for the advance-notice stepper, in hours.
  static const noticeSteps = [1, 2, 4, 6, 12, 24, 48, 72];

  final int advanceNoticeHours;

  /// Clients may request same-day slots.
  final bool urgentBookings;

  BookingRules copyWith({int? advanceNoticeHours, bool? urgentBookings}) =>
      BookingRules(
        advanceNoticeHours: advanceNoticeHours ?? this.advanceNoticeHours,
        urgentBookings: urgentBookings ?? this.urgentBookings,
      );
}

/// Everything on the My Availability page (Figma 256:608): a weekly
/// schedule that repeats, plus the booking rules.
class DesignerAvailability {
  const DesignerAvailability({
    required this.acceptingBookings,
    required this.days,
    required this.rules,
  });

  /// Master switch: off = clients cannot book at all.
  final bool acceptingBookings;

  /// By weekday, 1 = Monday … 7 = Sunday (`DateTime.weekday`).
  final Map<int, DaySchedule> days;
  final BookingRules rules;

  DaySchedule day(int weekday) =>
      days[weekday] ?? const DaySchedule(isOpen: false, slots: []);

  // Header tiles, always counted from the schedule.
  int get daysOpen =>
      days.values.where((d) => d.isOpen && d.slots.isNotEmpty).length;
  int get slotsPerWeek => days.values.fold(0, (n, d) => n + d.bookable.length);
  int get clientSpots => days.values.fold(0, (n, d) => n + d.clientSpots);

  DesignerAvailability copyWith({
    bool? acceptingBookings,
    BookingRules? rules,
  }) => DesignerAvailability(
    acceptingBookings: acceptingBookings ?? this.acceptingBookings,
    days: days,
    rules: rules ?? this.rules,
  );

  DesignerAvailability withDay(int weekday, DaySchedule schedule) =>
      DesignerAvailability(
        acceptingBookings: acceptingBookings,
        days: {...days, weekday: schedule},
        rules: rules,
      );
}

/// Why the designer is unavailable. Order = display order.
enum UnavailableReason {
  personal('Personal'),
  travel('Travel'),
  holiday('Holiday'),
  health('Health'),
  other('Other');

  const UnavailableReason(this.label);

  final String label;
}

/// One blocked day, or part of one (Figma 124:1800).
class UnavailableBlock {
  const UnavailableBlock({
    required this.id,
    required this.date,
    required this.reason,
    this.start,
    this.end,
    this.note = '',
  });

  final String id;

  /// Day only.
  final DateTime date;

  /// Minutes after midnight; both `null` = the whole day.
  final int? start;
  final int? end;
  final UnavailableReason reason;
  final String note;

  bool get fullDay => start == null || end == null;
}

/// What "Save Unavailable Time" sends: the same block for every date.
class UnavailableDraft {
  const UnavailableDraft({
    required this.dates,
    required this.reason,
    this.start,
    this.end,
    this.note = '',
  });

  final List<DateTime> dates;
  final int? start;
  final int? end;
  final UnavailableReason reason;
  final String note;
}

const maxUnavailableNote = 200;

/// Same calendar day?
bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// The signed-in designer's working hours and blocked time. Mock now, API
/// later (`/me/availability`, `/me/unavailable`).
abstract interface class DesignerAvailabilityRepository {
  Future<DesignerAvailability> loadAvailability();

  /// Saves the whole page; returns what the server stored.
  Future<DesignerAvailability> saveAvailability(DesignerAvailability value);

  /// Blocked time, soonest first.
  Future<List<UnavailableBlock>> loadBlocks();

  /// One block per date of [draft].
  Future<List<UnavailableBlock>> addBlocks(UnavailableDraft draft);

  Future<void> removeBlock(String id);
}
