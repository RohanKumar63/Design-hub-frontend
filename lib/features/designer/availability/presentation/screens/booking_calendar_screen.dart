import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_decor.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/confirm_dialog.dart';
import '../../../bookings/domain/designer_booking.dart';
import '../../../bookings/domain/designer_booking_repository.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../domain/availability.dart';
import '../widgets/schedule_widgets.dart';

enum _View { month, week, day }

/// DESIGNER: Booking Calendar (Figma 124:1385). Month / week / day views
/// with a dot on days that have bookings or blocked time, the selected
/// day's bookings, and the rest of that week.
class BookingCalendarScreen extends StatefulWidget {
  const BookingCalendarScreen({
    super.key,
    this.bookings,
    this.availability,
    this.today,
    this.calendarPath = AppRoutes.designerBookingCalendar,
    this.bookingPath = AppRoutes.designerBookingDetails,
  });

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerBookingRepository? bookings;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerAvailabilityRepository? availability;

  /// "Today" (tests pass a fixed date).
  final DateTime? today;

  /// Where this calendar is mounted (Bookings tab by default, or the
  /// Profile tab), so the pages it opens stay in the same tab.
  final String calendarPath;

  /// Route of a booking's details, by id.
  final String Function(String id) bookingPath;

  @override
  State<BookingCalendarScreen> createState() => _BookingCalendarScreenState();
}

class _BookingCalendarScreenState extends State<BookingCalendarScreen> {
  DesignerBookingRepository get _bookingRepository =>
      widget.bookings ?? Services.instance.designerBookings;

  DesignerAvailabilityRepository get _availability =>
      widget.availability ?? Services.instance.designerAvailability;

  late final DateTime _today = dateOnly(widget.today ?? DateTime.now());
  late DateTime _selected = _today;
  _View _view = _View.month;

  List<DesignerBooking>? _bookings;
  List<UnavailableBlock> _blocks = const [];
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load(first: true);
  }

  Future<void> _load({bool first = false}) async {
    setState(() => _failed = false);
    try {
      final (bookings, blocks) = await (
        _bookingRepository.loadBookings(),
        _availability.loadBlocks(),
      ).wait;
      if (!mounted) return;
      // Cancelled bookings do not take time on the calendar.
      final active = bookings
          .where((b) => b.status != DesignerBookingStatus.cancelled)
          .toList();
      setState(() {
        _bookings = active;
        _blocks = blocks;
        if (first) _selected = _startDate(active);
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  /// Opens on today when it has bookings, otherwise on the next booked day
  /// (or the next upcoming booking), so the page never opens empty.
  DateTime _startDate(List<DesignerBooking> bookings) {
    if (bookings.any((b) => sameDay(b.startAt, _today))) return _today;
    final days =
        bookings
            .where((b) => b.status.isUpcoming)
            .map((b) => dateOnly(b.startAt))
            .toList()
          ..sort();
    if (days.isEmpty) return _today;
    return days.firstWhere(
      (d) => !d.isBefore(_today),
      orElse: () => days.first,
    );
  }

  List<DesignerBooking> _on(DateTime day) =>
      (_bookings ?? const <DesignerBooking>[])
          .where((b) => sameDay(b.startAt, day))
          .toList()
        ..sort((a, b) => a.startAt.compareTo(b.startAt));

  List<UnavailableBlock> _blocksOn(DateTime day) =>
      _blocks.where((b) => sameDay(b.date, day)).toList();

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// ‹ › move by the current view's unit.
  void _step(int direction) => setState(() {
    final d = _selected;
    _selected = switch (_view) {
      _View.month => DateTime(d.year, d.month + direction),
      _View.week => DateTime(d.year, d.month, d.day + 7 * direction),
      _View.day => DateTime(d.year, d.month, d.day + direction),
    };
  });

  String get _periodLabel {
    switch (_view) {
      case _View.month:
        return Formatters.monthYear(_selected);
      case _View.week:
        final week = sundayWeek(_selected);
        return '${Formatters.dayMonth(week.first)} – '
            '${Formatters.dateMedium(week.last)}';
      case _View.day:
        return Formatters.dateMedium(_selected);
    }
  }

  Future<void> _addUnavailable() async {
    final saved = await context.push<Object?>(
      AppRoutes.designerAddUnavailable(
        date: _selected,
        calendar: widget.calendarPath,
      ),
    );
    if (saved != null && mounted) {
      await _load();
      _toast('Unavailable time saved');
    }
  }

  Future<void> _removeBlock(UnavailableBlock block) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Remove unavailable time?',
      message:
          'Clients will be able to book '
          '${Formatters.dayMonth(block.date)} again.',
      confirmLabel: 'Remove',
      cancelLabel: 'Keep',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await _availability.removeBlock(block.id);
      if (!mounted) return;
      await _load();
      _toast('Unavailable time removed');
    } catch (_) {
      if (mounted) _toast('Could not remove. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DesignerTopBar(
              leading: DesignerBackLink(
                onTap: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.designerBookings),
                color: AppColors.primary,
              ),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              avatarSize: 32,
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    designerNavClearance(context),
                  ),
                  children: [
                    _Title(onAdd: _addUnavailable),
                    const SizedBox(height: 24),
                    if (_bookings == null)
                      _failed
                          ? DesignerMessage(
                              text: 'Could not load your calendar.',
                              actionLabel: 'Retry',
                              onAction: _load,
                            )
                          : const DesignerLoading()
                    else
                      ..._content(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _content() {
    final bookings = _on(_selected);
    final blocks = _blocksOn(_selected);
    final count = bookings.length;
    // Later days of the selected week that have bookings.
    final upcoming = [
      for (final d in sundayWeek(_selected))
        if (d.isAfter(_selected) && _on(d).isNotEmpty) (d, _on(d).length),
    ];
    return [
      _CalendarCard(
        view: _view,
        label: _periodLabel,
        selected: _selected,
        today: _today,
        hasBooking: (d) => _on(d).isNotEmpty,
        hasBlock: (d) => _blocksOn(d).isNotEmpty,
        onView: (v) => setState(() => _view = v),
        onStep: _step,
        onSelect: (d) => setState(() => _selected = d),
      ),
      const SizedBox(height: 24),
      Row(
        children: [
          Expanded(
            child: Text(
              'Bookings for ${Formatters.date(_selected)}',
              style: AppText.heading(
                size: 18,
                weight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            '$count ${count == 1 ? 'Booking' : 'Bookings'}',
            style: AppText.body(
              size: 12,
              weight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      for (final block in blocks) ...[
        _BlockRow(block: block, onRemove: () => _removeBlock(block)),
        const SizedBox(height: 10),
      ],
      if (bookings.isEmpty && blocks.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Text(
            'No bookings on this day.',
            textAlign: TextAlign.center,
            style: AppText.body(size: 13, color: AppColors.textSecondary),
          ),
        ),
      for (final b in bookings) ...[
        _BookingCard(
          booking: b,
          onTap: () => context.push(widget.bookingPath(b.id)),
        ),
        const SizedBox(height: 10),
      ],
      if (upcoming.isNotEmpty) ...[
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                'Upcoming This Week',
                style: AppText.heading(
                  size: 18,
                  weight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Semantics(
              button: true,
              label: 'View All bookings',
              excludeSemantics: true,
              child: InkWell(
                onTap: () => context.go(AppRoutes.designerBookings),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Text(
                        'View All',
                        style: AppText.body(
                          size: 12,
                          weight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const AppIcon(
                        AppIcons.arrowRight,
                        size: 14,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 54,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: upcoming.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final (date, n) = upcoming[i];
              return _UpcomingChip(
                date: date,
                count: n,
                onTap: () => setState(() => _selected = date),
              );
            },
          ),
        ),
      ],
    ];
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Booking Calendar',
                style: AppText.heading(
                  size: 28,
                  weight: FontWeight.w800,
                  color: AppColors.primary,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Manage your schedule and stay organized.',
                style: AppText.body(
                  size: 13,
                  weight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: 'Add Unavailable Time',
          excludeSemantics: true,
          child: Material(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onAdd,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppIcon(
                      AppIcons.plus,
                      size: 14,
                      color: AppColors.onPrimary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Add Unavailable Time',
                      style: AppText.body(
                        size: 11,
                        weight: FontWeight.w700,
                        color: AppColors.surface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CalendarCard extends StatelessWidget {
  const _CalendarCard({
    required this.view,
    required this.label,
    required this.selected,
    required this.today,
    required this.hasBooking,
    required this.hasBlock,
    required this.onView,
    required this.onStep,
    required this.onSelect,
  });

  final _View view;
  final String label;
  final DateTime selected;
  final DateTime today;
  final bool Function(DateTime) hasBooking;
  final bool Function(DateTime) hasBlock;
  final ValueChanged<_View> onView;
  final ValueChanged<int> onStep;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    Widget arrow(String icon, String name, int direction) => Semantics(
      button: true,
      label: name,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onStep(direction),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            boxShadow: AppDecor.cardShadows,
          ),
          child: AppIcon(icon, size: 14, color: AppColors.textPrimary),
        ),
      ),
    );
    final days = switch (view) {
      _View.month => monthCells(selected),
      _View.week => sundayWeek(selected),
      _View.day => const <DateTime>[],
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppDecor.cardShadows,
      ),
      child: Column(
        children: [
          Row(
            children: [
              arrow(AppIcons.chevronLeft, 'Previous', -1),
              const SizedBox(width: 6),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: AppText.heading(
                      size: 16,
                      weight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              arrow(AppIcons.chevronRight, 'Next', 1),
              const SizedBox(width: 6),
              _Segments(view: view, onView: onView),
            ],
          ),
          if (days.isNotEmpty) ...[
            const SizedBox(height: 16),
            WeekdayHeader(
              style: AppText.body(
                size: 12,
                weight: FontWeight.w600,
                color: AppColors.textDisabled,
              ),
            ),
            const SizedBox(height: 16),
            DayGrid(
              days: days,
              cell: (d) => _DayCell(
                day: d,
                selected: sameDay(d, selected),
                isToday: sameDay(d, today),
                faded: view == _View.month && d.month != selected.month,
                booked: hasBooking(d),
                blocked: hasBlock(d),
                onTap: () => onSelect(d),
              ),
            ),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 16),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Legend(color: AppColors.success, label: 'Booked'),
              _Legend(color: AppColors.textDisabled, label: 'Unavailable'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Segments extends StatelessWidget {
  const _Segments({required this.view, required this.onView});

  final _View view;
  final ValueChanged<_View> onView;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final v in _View.values)
            Semantics(
              button: true,
              selected: v == view,
              label: '${v.name[0].toUpperCase()}${v.name.substring(1)} view',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => onView(v),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: v == view ? AppColors.primary : null,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${v.name[0].toUpperCase()}${v.name.substring(1)}',
                    style: AppText.body(
                      size: 11,
                      weight: v == view ? FontWeight.w700 : FontWeight.w600,
                      color: v == view
                          ? AppColors.surface
                          : AppColors.textSecondary,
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

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.isToday,
    required this.faded,
    required this.booked,
    required this.blocked,
    required this.onTap,
  });

  final DateTime day;
  final bool selected;
  final bool isToday;

  /// Belongs to the previous / next month.
  final bool faded;
  final bool booked;
  final bool blocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dot = booked
        ? (selected ? AppColors.surface : AppColors.success)
        : blocked
        ? (selected ? AppColors.surface : AppColors.textDisabled)
        : Colors.transparent;
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${Formatters.dateMedium(day)}'
          '${booked ? ', has bookings' : ''}'
          '${blocked ? ', unavailable' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : null,
            shape: BoxShape.circle,
            border: isToday && !selected
                ? Border.all(color: AppColors.primary)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.day}',
                style: AppText.body(
                  size: 13,
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.surface
                      : faded
                      ? AppColors.textDisabled
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppText.body(
            size: 11,
            weight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// A blocked day / time on the selected date, with a remove button.
class _BlockRow extends StatelessWidget {
  const _BlockRow({required this.block, required this.onRemove});

  final UnavailableBlock block;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final time = block.fullDay
        ? 'Full day'
        : '${Formatters.minutesOfDay(block.start!)} - '
              '${Formatters.minutesOfDay(block.end!)}';
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const AppIcon(
            AppIcons.circleX,
            size: 20,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Unavailable · $time',
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  block.note.isEmpty
                      ? block.reason.label
                      : '${block.reason.label} · ${block.note}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(size: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove unavailable time',
            onPressed: onRemove,
            icon: const AppIcon(
              AppIcons.trash2,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.booking, required this.onTap});

  final DesignerBooking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final meta = AppText.body(
      size: 10,
      weight: FontWeight.w500,
      color: AppColors.textDisabled,
    );
    final place = b.mode == BookingMode.online
        ? 'Online'
        : 'Studio / In-person';
    return Semantics(
      button: true,
      label:
          '${b.clientName}, ${b.serviceName}, '
          '${Formatters.timeRange(b.startAt, b.endAt)}',
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AppImage(b.thumbnailUrl, width: 56, height: 56),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.clientName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 14,
                          weight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        b.serviceName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 11,
                          weight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 12,
                        runSpacing: 2,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AppIcon(
                                AppIcons.clock,
                                size: 12,
                                color: AppColors.textDisabled,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                Formatters.timeRange(b.startAt, b.endAt),
                                style: meta,
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AppIcon(
                                AppIcons.mapPin,
                                size: 12,
                                color: AppColors.textDisabled,
                              ),
                              const SizedBox(width: 4),
                              Text(place, style: meta),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const AppIcon(
                  AppIcons.chevronRight,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UpcomingChip extends StatelessWidget {
  const _UpcomingChip({
    required this.date,
    required this.count,
    required this.onTap,
  });

  final DateTime date;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bookings = '$count ${count == 1 ? 'Booking' : 'Bookings'}';
    return Semantics(
      button: true,
      label: '${Formatters.dayMonth(date)}, $bookings',
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      Formatters.dayMonth(date),
                      style: AppText.body(
                        size: 12,
                        weight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  bookings,
                  style: AppText.body(
                    size: 10,
                    weight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
