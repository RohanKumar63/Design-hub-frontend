import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/utils/text_scale.dart';
import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../content/presentation/widgets/editor_widgets.dart'
    show confirmDiscard;
import '../../domain/availability.dart';
import '../widgets/schedule_widgets.dart';

/// DESIGNER: My Availability (Figma 256:608). A weekly schedule: pick a
/// day, set its time slots and how many clients each takes, plus the
/// booking rules. Changes are kept on the page until Save; customers'
/// booking slots follow what is saved.
class MyAvailabilityScreen extends StatefulWidget {
  const MyAvailabilityScreen({super.key, this.repository, this.today});

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerAvailabilityRepository? repository;

  /// "Today" (tests pass a fixed date).
  final DateTime? today;

  @override
  State<MyAvailabilityScreen> createState() => _MyAvailabilityScreenState();
}

enum _SaveState { saved, dirty, saving }

class _MyAvailabilityScreenState extends State<MyAvailabilityScreen> {
  // Presets of the "Quick add" chips (minutes after midnight).
  static const _quick = [
    ('Morning', 9 * 60, 13 * 60),
    ('Afternoon', 14 * 60, 18 * 60),
    ('Evening', 18 * 60, 21 * 60),
  ];

  DesignerAvailabilityRepository get _repository =>
      widget.repository ?? Services.instance.designerAvailability;

  late final DateTime _today = dateOnly(widget.today ?? DateTime.now());
  late DateTime _selected = _today;

  DesignerAvailability? _value;
  List<UnavailableBlock> _blocks = const [];
  bool _failed = false;
  _SaveState _save = _SaveState.saved;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final (value, blocks) = await (
        _repository.loadAvailability(),
        _repository.loadBlocks(),
      ).wait;
      if (!mounted) return;
      setState(() {
        _value = value;
        _blocks = blocks;
        _save = _SaveState.saved;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _edit(DesignerAvailability next) => setState(() {
    _value = next;
    _save = _SaveState.dirty;
  });

  // ---- The selected day ----

  int get _weekday => _selected.weekday;
  DaySchedule get _day => _value!.day(_weekday);

  void _editDay(DaySchedule day) => _edit(_value!.withDay(_weekday, day));

  bool _fits(TimeWindow window, {String? ignoring}) => !_day.slots.any(
    (s) => !identical(s, window) && s.id != ignoring && s.overlaps(window),
  );

  void _addSlot(int start, int end) {
    final window = TimeWindow(id: '', start: start, end: end, capacity: 1);
    if (_day.slots.any((s) => s.overlaps(window))) {
      return _toast('That time overlaps another slot.');
    }
    // Adding a slot to a day that is off opens it.
    _editDay(_day.copyWith(isOpen: true, slots: [..._day.slots, window]));
  }

  /// A day can hold any number of slots; they only must not overlap. The
  /// picker opens on the first free hour and knows the taken times.
  Future<void> _addCustom() async {
    final free = _firstFree();
    final range = await pickTimeRange(
      context,
      title: 'Add time slot',
      start: free.$1,
      end: free.$2,
      confirmLabel: 'Add slot',
      taken: [for (final s in _day.slots) (s.start, s.end)],
    );
    if (range != null && mounted) _addSlot(range.start, range.end);
  }

  /// The first free hour of the selected day (earliest gap of at least an
  /// hour from 6 AM, else any gap that fits the shortest slot).
  (int, int) _firstFree() {
    final slots = [..._day.slots]..sort((a, b) => a.start.compareTo(b.start));
    for (final need in [60, minSlotMinutes]) {
      var cursor = 6 * 60;
      for (final s in slots) {
        if (s.start - cursor >= need) return (cursor, cursor + need);
        if (s.end > cursor) cursor = s.end;
      }
      if (24 * 60 - cursor >= need) return (cursor, cursor + need);
    }
    return (10 * 60, 11 * 60);
  }

  Future<void> _editTime(TimeWindow slot) async {
    final range = await pickTimeRange(
      context,
      title: 'Edit time slot',
      start: slot.start,
      end: slot.end,
      confirmLabel: 'Update',
      taken: [
        for (final s in _day.slots)
          if (!identical(s, slot)) (s.start, s.end),
      ],
    );
    if (range == null || !mounted) return;
    final changed = slot.copyWith(start: range.start, end: range.end);
    final others = _day.slots.where((s) => !identical(s, slot));
    if (others.any((s) => s.overlaps(changed))) {
      return _toast('That time overlaps another slot.');
    }
    _editDay(_day.copyWith(slots: [...others, changed]));
  }

  void _replace(TimeWindow slot, TimeWindow changed) => _editDay(
    _day.copyWith(
      slots: [for (final s in _day.slots) identical(s, slot) ? changed : s],
    ),
  );

  void _remove(TimeWindow slot) => _editDay(
    _day.copyWith(slots: _day.slots.where((s) => !identical(s, slot)).toList()),
  );

  // ---- Rules ----

  void _stepNotice(int direction) {
    const steps = BookingRules.noticeSteps;
    final rules = _value!.rules;
    var i = steps.indexOf(rules.advanceNoticeHours);
    if (i < 0) i = steps.indexWhere((s) => s >= rules.advanceNoticeHours);
    if (i < 0) i = steps.length - 1;
    final next = (i + direction).clamp(0, steps.length - 1);
    _edit(
      _value!.copyWith(rules: rules.copyWith(advanceNoticeHours: steps[next])),
    );
  }

  // ---- Save / leave ----

  Future<void> _saveChanges() async {
    final value = _value;
    if (value == null || _save != _SaveState.dirty) return;
    setState(() => _save = _SaveState.saving);
    try {
      final stored = await _repository.saveAvailability(value);
      if (!mounted) return;
      setState(() {
        _value = stored;
        _save = _SaveState.saved;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _save = _SaveState.dirty);
      _toast('Could not save. Try again.');
    }
  }

  Future<void> _back() async {
    if (_save != _SaveState.saved && !await confirmDiscard(context)) return;
    if (!mounted) return;
    context.canPop() ? context.pop() : context.go(AppRoutes.designerAccount);
  }

  // ---- Week ----

  void _shiftWeek(int weeks) => setState(
    () => _selected = DateTime(
      _selected.year,
      _selected.month,
      _selected.day + 7 * weeks,
    ),
  );

  Future<void> _openCalendar() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selected,
      firstDate: DateTime(_today.year - 1),
      lastDate: DateTime(_today.year + 2),
    );
    if (picked != null && mounted) setState(() => _selected = picked);
  }

  bool _blocked(DateTime date) =>
      _blocks.any((b) => b.fullDay && sameDay(b.date, date));

  @override
  Widget build(BuildContext context) {
    final value = _value;
    return PopScope(
      canPop: _save == _SaveState.saved,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: ColoredBox(
        color: AppColors.background,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: TextButton.icon(
                    onPressed: _back,
                    icon: const AppIcon(
                      AppIcons.chevronLeft,
                      size: 22,
                      color: AppColors.primary,
                    ),
                    label: Text(
                      'Back',
                      style: AppText.body(
                        size: 14,
                        weight: FontWeight.w500,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: value == null
                    ? Center(
                        child: _failed
                            ? DesignerMessage(
                                text: 'Could not load your availability.',
                                actionLabel: 'Retry',
                                onAction: _load,
                              )
                            : const DesignerLoading(),
                      )
                    : _content(value),
              ),
              if (value != null)
                _SaveBar(
                  state: _save,
                  onSave: _saveChanges,
                  // Inside the shell this padding already includes the nav.
                  bottom: MediaQuery.paddingOf(context).bottom + 10,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(DesignerAvailability value) {
    final week = mondayWeek(_selected);
    final day = _day;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      children: [
        Text(
          'My Availability',
          style: AppText.heading(
            size: 27,
            weight: FontWeight.w700,
            color: AppColors.primary,
            height: 34 / 27,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Pick a day, then add the time slots clients can book.',
          style: AppText.body(
            size: 12.5,
            color: AppColors.textSecondary,
            height: 18 / 12.5,
          ),
        ),
        const SizedBox(height: 20),
        _AcceptingCard(
          accepting: value.acceptingBookings,
          onChanged: (v) => _edit(value.copyWith(acceptingBookings: v)),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            _Stat(value: '${value.daysOpen}/7', label: 'Days open'),
            const SizedBox(width: 8),
            _Stat(value: '${value.slotsPerWeek}', label: 'Slots per week'),
            const SizedBox(width: 8),
            _Stat(value: '${value.clientSpots}', label: 'Client spots'),
          ],
        ),
        const SizedBox(height: 24),
        _WeekBar(
          week: week,
          onPrevious: () => _shiftWeek(-1),
          onNext: () => _shiftWeek(1),
          onCalendar: _openCalendar,
          onToday: sameDay(_selected, _today)
              ? null
              : () => setState(() => _selected = _today),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            for (final (i, date) in week.indexed) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: _DayTile(
                  date: date,
                  schedule: value.day(date.weekday),
                  blocked: _blocked(date),
                  selected: sameDay(date, _selected),
                  isToday: sameDay(date, _today),
                  onTap: () => setState(() => _selected = date),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        _DayCard(
          date: _selected,
          isToday: sameDay(_selected, _today),
          schedule: day,
          blocked: _blocked(_selected),
          onOpen: (v) => _editDay(day.copyWith(isOpen: v)),
          onEditTime: _editTime,
          onRemove: _remove,
          onCapacity: (slot, capacity) =>
              _replace(slot, slot.copyWith(capacity: capacity)),
          quick: [
            for (final (name, start, end) in _quick)
              (
                '$name ${_shortRange(start, end)}',
                _fits(TimeWindow(id: '', start: start, end: end, capacity: 1))
                    ? () => _addSlot(start, end)
                    : null,
              ),
          ],
          onAddCustom: _addCustom,
        ),
        const SizedBox(height: 24),
        Text(
          'BOOKING RULES',
          style: AppText.body(
            size: 11,
            weight: FontWeight.w600,
            color: AppColors.textSecondary,
            letterSpacing: 0.88,
          ),
        ),
        const SizedBox(height: 8),
        _RulesCard(
          rules: value.rules,
          onNotice: _stepNotice,
          onUrgent: (v) => _edit(
            value.copyWith(rules: value.rules.copyWith(urgentBookings: v)),
          ),
        ),
      ],
    );
  }

  /// 540, 780 → "09AM–01PM".
  static String _shortRange(int start, int end) {
    String part(int m) {
      final h = m ~/ 60;
      final hour = h % 12 == 0 ? 12 : h % 12;
      return '${hour.toString().padLeft(2, '0')}${h < 12 ? 'AM' : 'PM'}';
    }

    return '${part(start)}–${part(end)}';
  }
}

class _AcceptingCard extends StatelessWidget {
  const _AcceptingCard({required this.accepting, required this.onChanged});

  final bool accepting;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: accepting ? AppColors.primary : AppColors.textDisabled,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  accepting ? 'Accepting new bookings' : 'Bookings paused',
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w600,
                    color: AppColors.primary,
                    height: 20 / 14,
                  ),
                ),
                Text(
                  accepting
                      ? 'Clients can book your open slots.'
                      : 'Clients cannot book you right now.',
                  style: AppText.body(
                    size: 11.5,
                    color: AppColors.textSecondary,
                    height: 16 / 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          PillSwitch(
            value: accepting,
            onChanged: onChanged,
            label: 'Accepting new bookings',
            height: 32,
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: AppText.body(
                size: 20,
                color: AppColors.background,
                height: 26 / 20,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(
                size: 10.5,
                color: AppColors.background.withValues(alpha: 0.85),
                height: 14 / 10.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ‹ September 2026 ˅ › with the week range under it, and "Today".
class _WeekBar extends StatelessWidget {
  const _WeekBar({
    required this.week,
    required this.onPrevious,
    required this.onNext,
    required this.onCalendar,
    required this.onToday,
  });

  final List<DateTime> week;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onCalendar;

  /// `null` when today is already selected.
  final VoidCallback? onToday;

  @override
  Widget build(BuildContext context) {
    Widget arrow(String icon, String label, VoidCallback onTap) => Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.background,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Center(
            child: AppIcon(icon, size: 16, color: AppColors.primary),
          ),
        ),
      ),
    );
    return Row(
      children: [
        arrow(AppIcons.chevronLeft, 'Previous week', onPrevious),
        Expanded(
          child: Semantics(
            button: true,
            label: 'Open calendar, ${Formatters.monthYear(week.last)}',
            excludeSemantics: true,
            child: InkWell(
              onTap: onCalendar,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            Formatters.monthYear(week.last),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.heading(
                              size: 17,
                              weight: FontWeight.w600,
                              color: AppColors.primary,
                              height: 22 / 17,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        const AppIcon(
                          AppIcons.chevronDown,
                          size: 13,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                    Text(
                      '${Formatters.dayMonth(week.first)} – '
                      '${Formatters.dayMonth(week.last)}',
                      style: AppText.body(
                        size: 10.5,
                        color: AppColors.textSecondary,
                        height: 14 / 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        arrow(AppIcons.chevronRight, 'Next week', onNext),
        const SizedBox(width: 12),
        Semantics(
          button: true,
          enabled: onToday != null,
          label: 'Today',
          excludeSemantics: true,
          child: Opacity(
            opacity: onToday == null ? 0.5 : 1,
            child: Material(
              color: AppColors.primary,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onToday,
                child: SizedBox(
                  height: 40,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const AppIcon(
                          AppIcons.calendar,
                          size: 14,
                          color: AppColors.background,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Today',
                          style: AppText.body(
                            size: 12.5,
                            weight: FontWeight.w700,
                            color: AppColors.background,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.date,
    required this.schedule,
    required this.blocked,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime date;
  final DaySchedule schedule;

  /// Blocked for the whole day by "Add Unavailable Time".
  final bool blocked;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = blocked ? 0 : schedule.bookable.length;
    final off = count == 0;
    final status = off ? 'Off' : '$count ${count == 1 ? 'slot' : 'slots'}';
    final ink = selected
        ? AppColors.background
        : off
        ? AppColors.textDisabled
        : AppColors.primary;
    return Semantics(
      button: true,
      selected: selected,
      label: '${Formatters.weekdayDayMonth(date)}, $status',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              // Three lines of text; taller with larger system text.
              height: 82 * textGrowth(context).clamp(1.0, 1.6),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected
                      ? AppColors.primary
                      : off
                      ? AppColors.border
                      : AppColors.border,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    Formatters.weekdayShort(date),
                    style: AppText.body(
                      size: 11,
                      weight: FontWeight.w600,
                      color: ink,
                      height: 14 / 11,
                      letterSpacing: 0.33,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${date.day}',
                    style: AppText.body(
                      size: 19,
                      weight: FontWeight.w700,
                      color: ink,
                      height: 24 / 19,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.onPrimary.withValues(alpha: 0.18)
                          : off
                          ? AppColors.surfaceVariant
                          : AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        status,
                        maxLines: 1,
                        style: AppText.body(
                          size: 10,
                          weight: FontWeight.w600,
                          color: ink,
                          height: 14 / 9.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isToday)
              Positioned(
                top: -8,
                left: 2,
                right: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'TODAY',
                      style: AppText.body(
                        size: 10,
                        weight: FontWeight.w700,
                        color: AppColors.primary,
                        height: 12 / 8.5,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The selected day: open switch, its slots, quick add, custom slot.
class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.date,
    required this.isToday,
    required this.schedule,
    required this.blocked,
    required this.onOpen,
    required this.onEditTime,
    required this.onRemove,
    required this.onCapacity,
    required this.quick,
    required this.onAddCustom,
  });

  final DateTime date;
  final bool isToday;
  final DaySchedule schedule;
  final bool blocked;
  final ValueChanged<bool> onOpen;
  final ValueChanged<TimeWindow> onEditTime;
  final ValueChanged<TimeWindow> onRemove;
  final void Function(TimeWindow slot, int capacity) onCapacity;

  /// (label, add) per preset; `null` add = it would overlap a slot.
  final List<(String, VoidCallback?)> quick;
  final VoidCallback onAddCustom;

  @override
  Widget build(BuildContext context) {
    final slots = schedule.slots;
    final count = schedule.bookable.length;
    final spots = schedule.clientSpots;
    final weekday = Formatters.weekdayDayMonth(date).split(',').first;
    return Container(
      padding: const EdgeInsets.fromLTRB(17, 20, 17, 17),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isToday) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'TODAY',
                style: AppText.body(
                  size: 10,
                  weight: FontWeight.w700,
                  color: AppColors.background,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Formatters.weekdayDayMonth(date),
                      style: AppText.heading(
                        size: 21,
                        weight: FontWeight.w600,
                        color: AppColors.primary,
                        height: 28 / 21,
                      ),
                    ),
                    Text(
                      schedule.isOpen
                          ? '$count ${count == 1 ? 'slot' : 'slots'} · '
                                '$spots client ${spots == 1 ? 'spot' : 'spots'}'
                          : 'Day off',
                      style: AppText.body(
                        size: 11.5,
                        color: AppColors.textSecondary,
                        height: 16 / 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                schedule.isOpen ? 'Open' : 'Off',
                style: AppText.body(
                  size: 12,
                  weight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              PillSwitch(
                value: schedule.isOpen,
                onChanged: onOpen,
                label: 'Day open',
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            // The schedule repeats weekly.
            'Applies to every $weekday.',
            style: AppText.body(size: 10.5, color: AppColors.textSecondary),
          ),
          if (blocked) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const AppIcon(
                    AppIcons.info,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'You marked ${Formatters.dayMonth(date)} as '
                      'unavailable, so clients cannot book this date.',
                      style: AppText.body(
                        size: 11,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Opacity(
            opacity: schedule.isOpen ? 1 : 0.55,
            child: Column(
              children: [
                for (final slot in slots) ...[
                  _SlotCard(
                    slot: slot,
                    onEdit: () => onEditTime(slot),
                    onRemove: () => onRemove(slot),
                    onCapacity: (c) => onCapacity(slot, c),
                  ),
                  const SizedBox(height: 10),
                ],
                if (slots.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      'No time slots yet. Add one below.',
                      style: AppText.body(
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'QUICK ADD',
            style: AppText.body(
              size: 11,
              weight: FontWeight.w600,
              color: AppColors.textSecondary,
              letterSpacing: 0.88,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, add) in quick)
                _QuickChip(label: label, onTap: add),
            ],
          ),
          const SizedBox(height: 14),
          Center(
            child: Semantics(
              button: true,
              label: 'Add custom time slot',
              excludeSemantics: true,
              child: Material(
                color: AppColors.primary,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onAddCustom,
                  child: SizedBox(
                    height: 50,
                    width: 300,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const AppIcon(
                          AppIcons.plus,
                          size: 18,
                          color: AppColors.background,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Add custom time slot',
                          style: AppText.body(
                            size: 14,
                            weight: FontWeight.w600,
                            color: AppColors.background,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({
    required this.slot,
    required this.onEdit,
    required this.onRemove,
    required this.onCapacity,
  });

  final TimeWindow slot;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final ValueChanged<int> onCapacity;

  @override
  Widget build(BuildContext context) {
    final range =
        '${Formatters.minutesOfDay(slot.start)} – '
        '${Formatters.minutesOfDay(slot.end)}';
    Widget action(String icon, String label, VoidCallback onTap) => Semantics(
      button: true,
      label: '$label, $range',
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: Container(
          width: 35,
          height: 35,
          decoration: const BoxDecoration(
            color: AppColors.primaryLight,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: AppIcon(icon, size: 18, color: AppColors.primary),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                Container(
                  width: 4,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slot.label,
                        style: AppText.body(
                          size: 11,
                          weight: FontWeight.w600,
                          color: AppColors.textSecondary,
                          height: 14 / 11,
                        ),
                      ),
                      Text(
                        range,
                        style: AppText.body(
                          size: 15,
                          weight: FontWeight.w700,
                          color: AppColors.primary,
                          height: 22 / 15,
                        ),
                      ),
                      Text(
                        Formatters.hoursShort(slot.length),
                        style: AppText.body(
                          size: 11,
                          color: AppColors.textSecondary,
                          height: 15 / 11,
                        ),
                      ),
                    ],
                  ),
                ),
                action(AppIcons.pencil, 'Edit time', onEdit),
                const SizedBox(width: 10),
                action(AppIcons.trash2, 'Remove slot', onRemove),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(13, 5, 5, 5),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const AppIcon(
                  AppIcons.users,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Clients per slot',
                        style: AppText.body(
                          size: 12,
                          weight: FontWeight.w600,
                          color: AppColors.primary,
                          height: 16 / 12,
                        ),
                      ),
                      Text(
                        'Max people who can book this time',
                        style: AppText.body(
                          size: 10.5,
                          color: AppColors.textSecondary,
                          height: 14 / 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                StepButton(
                  icon: AppIcons.minus,
                  label: 'Fewer clients, $range',
                  onTap: slot.capacity > minSlotCapacity
                      ? () => onCapacity(slot.capacity - 1)
                      : null,
                ),
                SizedBox(
                  width: 28,
                  child: Text(
                    '${slot.capacity}',
                    textAlign: TextAlign.center,
                    style: AppText.body(
                      size: 18,
                      weight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                StepButton(
                  icon: AppIcons.plus,
                  label: 'More clients, $range',
                  filled: true,
                  onTap: slot.capacity < maxSlotCapacity
                      ? () => onCapacity(slot.capacity + 1)
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.onTap});

  final String label;

  /// `null` = already covered by a slot.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: 'Add $label',
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: Material(
          color: AppColors.background,
          shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppIcon(
                    AppIcons.plus,
                    size: 13,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: AppText.body(
                      size: 12,
                      weight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RulesCard extends StatelessWidget {
  const _RulesCard({
    required this.rules,
    required this.onNotice,
    required this.onUrgent,
  });

  final BookingRules rules;

  /// -1 = shorter, +1 = longer.
  final ValueChanged<int> onNotice;
  final ValueChanged<bool> onUrgent;

  @override
  Widget build(BuildContext context) {
    const steps = BookingRules.noticeSteps;
    final hours = rules.advanceNoticeHours;
    Widget row({
      required String icon,
      required String title,
      required String subtitle,
      required Widget trailing,
      bool divider = true,
      VoidCallback? onTap,
    }) => InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: divider
              ? const Border(bottom: BorderSide(color: AppColors.divider))
              : null,
        ),
        child: Row(
          children: [
            AppIcon(icon, size: 22, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppText.body(
                      size: 13,
                      weight: FontWeight.w600,
                      color: AppColors.primary,
                      height: 18 / 13,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: AppText.body(
                      size: 11,
                      color: AppColors.textSecondary,
                      height: 15 / 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing,
          ],
        ),
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          row(
            icon: AppIcons.clock,
            title: 'Advance notice',
            subtitle: 'Minimum time before a booking',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StepButton(
                  icon: AppIcons.minus,
                  label: 'Shorter notice',
                  size: 30,
                  onTap: hours > steps.first ? () => onNotice(-1) : null,
                ),
                SizedBox(
                  width: 58,
                  child: Text(
                    '$hours ${hours == 1 ? 'hour' : 'hours'}',
                    textAlign: TextAlign.center,
                    style: AppText.body(
                      size: 13,
                      weight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                StepButton(
                  icon: AppIcons.plus,
                  label: 'Longer notice',
                  size: 30,
                  filled: true,
                  onTap: hours < steps.last ? () => onNotice(1) : null,
                ),
              ],
            ),
          ),
          row(
            icon: AppIcons.zap,
            title: 'Urgent bookings',
            subtitle: 'Let clients request same-day slots',
            divider: false,
            trailing: PillSwitch(
              value: rules.urgentBookings,
              onChanged: onUrgent,
              label: 'Urgent bookings',
            ),
          ),
        ],
      ),
    );
  }
}

/// Pinned button: "Save changes" → "Saving…" → "All changes saved" + tick.
class _SaveBar extends StatelessWidget {
  const _SaveBar({
    required this.state,
    required this.onSave,
    required this.bottom,
  });

  final _SaveState state;
  final VoidCallback onSave;

  /// Space for the floating nav bar under the button.
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final label = switch (state) {
      _SaveState.saved => 'All changes saved',
      _SaveState.dirty => 'Save changes',
      _SaveState.saving => 'Saving…',
    };
    return Container(
      padding: EdgeInsets.fromLTRB(20, 11, 20, bottom),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Semantics(
        button: true,
        enabled: state == _SaveState.dirty,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: AppColors.primary,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: state == _SaveState.dirty ? onSave : null,
            child: SizedBox(
              height: 54,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: AppText.body(
                      size: 15,
                      weight: FontWeight.w600,
                      color: AppColors.surface,
                    ),
                  ),
                  // The tick is an icon: the app font has no "✓" glyph.
                  if (state == _SaveState.saved) ...[
                    const SizedBox(width: 6),
                    const AppIcon(
                      AppIcons.check,
                      size: 16,
                      color: AppColors.surface,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
