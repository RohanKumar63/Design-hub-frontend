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
import '../../../../../core/widgets/confirm_dialog.dart';
import '../../../bookings/domain/designer_booking.dart';
import '../../../bookings/domain/designer_booking_repository.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../content/presentation/widgets/editor_widgets.dart'
    show confirmDiscard;
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../domain/availability.dart';
import '../widgets/schedule_widgets.dart';

/// DESIGNER: Add Unavailable Time (Figma 124:1800). Pick one or more
/// dates, the whole day or a time range, a reason and an optional note.
/// Clients cannot book the blocked time. Pops `true` when saved.
class AddUnavailableScreen extends StatefulWidget {
  const AddUnavailableScreen({
    super.key,
    this.initialDate,
    this.repository,
    this.bookings,
    this.today,
  });

  /// Pre-selected (the day open on the calendar), if it is not in the past.
  final DateTime? initialDate;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerAvailabilityRepository? repository;

  /// To warn about bookings on the chosen dates.
  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerBookingRepository? bookings;

  /// "Today" (tests pass a fixed date).
  final DateTime? today;

  @override
  State<AddUnavailableScreen> createState() => _AddUnavailableScreenState();
}

class _AddUnavailableScreenState extends State<AddUnavailableScreen> {
  DesignerBookingRepository get _bookingRepository =>
      widget.bookings ?? Services.instance.designerBookings;

  DesignerAvailabilityRepository get _repository =>
      widget.repository ?? Services.instance.designerAvailability;

  late final DateTime _today = dateOnly(widget.today ?? DateTime.now());
  late DateTime _month;
  final Set<DateTime> _dates = {};
  bool _fullDay = true;
  int _start = 10 * 60;
  int _end = 14 * 60;
  UnavailableReason _reason = UnavailableReason.personal;
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDate == null
        ? null
        : dateOnly(widget.initialDate!);
    if (initial != null && !initial.isBefore(_today)) _dates.add(initial);
    final focus = _dates.firstOrNull ?? _today;
    _month = DateTime(focus.year, focus.month);
    _note.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  bool get _dirty => _dates.isNotEmpty || _note.text.isNotEmpty || !_fullDay;

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _toggle(DateTime day) {
    if (day.isBefore(_today)) return;
    setState(() => _dates.contains(day) ? _dates.remove(day) : _dates.add(day));
  }

  Future<void> _pickTime() async {
    final range = await pickTimeRange(
      context,
      title: 'Unavailable from',
      start: _start,
      end: _end,
    );
    if (range == null || !mounted) return;
    setState(() {
      _fullDay = false;
      _start = range.start;
      _end = range.end;
    });
  }

  /// Bookings that fall inside what is about to be blocked.
  Future<int> _conflicts() async {
    try {
      final all = await _bookingRepository.loadBookings();
      return all.where((b) {
        if (b.status != DesignerBookingStatus.confirmed) return false;
        if (!_dates.any((d) => sameDay(d, b.startAt))) return false;
        if (_fullDay) return true;
        final from = b.startAt.hour * 60 + b.startAt.minute;
        final to = b.endAt.hour * 60 + b.endAt.minute;
        return from < _end && _start < to;
      }).length;
    } catch (_) {
      return 0; // The warning is a courtesy; saving still works.
    }
  }

  Future<void> _save() async {
    if (_dates.isEmpty) return _toast('Select at least one date');
    setState(() => _busy = true);
    final conflicts = await _conflicts();
    if (!mounted) return;
    if (conflicts > 0) {
      final proceed = await showConfirmDialog(
        context,
        title: 'You have bookings then',
        message:
            '$conflicts confirmed ${conflicts == 1 ? 'booking falls' : 'bookings fall'} '
            'in this time. Blocking it stops new bookings but does not '
            'cancel existing ones.',
        confirmLabel: 'Block anyway',
        cancelLabel: 'Go back',
      );
      if (!mounted) return;
      if (!proceed) return setState(() => _busy = false);
    }
    try {
      await _repository.addBlocks(
        UnavailableDraft(
          dates: _dates.toList()..sort(),
          start: _fullDay ? null : _start,
          end: _fullDay ? null : _end,
          reason: _reason,
          note: _note.text.trim(),
        ),
      );
      if (mounted) context.pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast('Could not save. Try again.');
    }
  }

  Future<void> _back() async {
    if (_dirty && !await confirmDiscard(context)) return;
    if (!mounted) return;
    context.canPop()
        ? context.pop()
        : context.go(AppRoutes.designerBookingCalendar);
  }

  @override
  Widget build(BuildContext context) {
    final section = AppText.heading(
      size: 18,
      weight: FontWeight.w700,
      color: AppColors.primary,
    );
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: ColoredBox(
        color: AppColors.background,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              DesignerTopBar(
                leading: DesignerBackLink(
                  onTap: _back,
                  color: AppColors.primary,
                ),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                avatarSize: 32,
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    designerNavClearance(context),
                  ),
                  children: [
                    const _Hero(),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: Text('Select Date', style: section)),
                        if (_dates.isNotEmpty)
                          Semantics(
                            button: true,
                            label: 'Clear Dates',
                            excludeSemantics: true,
                            child: InkWell(
                              onTap: () => setState(_dates.clear),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Text(
                                  'Clear Dates',
                                  style:
                                      AppText.body(
                                        size: 12,
                                        weight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ).copyWith(
                                        decoration: TextDecoration.underline,
                                      ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _DatePicker(
                      month: _month,
                      today: _today,
                      selected: _dates,
                      onMonth: (direction) => setState(
                        () => _month = DateTime(
                          _month.year,
                          _month.month + direction,
                        ),
                      ),
                      onToggle: _toggle,
                    ),
                    if (_dates.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${_dates.length} '
                        '${_dates.length == 1 ? 'date' : 'dates'} selected',
                        style: AppText.body(
                          size: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text('Select Time', style: section),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _TimeOption(
                            title: 'Full Day',
                            subtitle: 'Block the entire day',
                            selected: _fullDay,
                            onTap: () => setState(() => _fullDay = true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _TimeOption(
                            title: 'Custom Time',
                            subtitle: _fullDay
                                ? 'Select specific time'
                                : '${Formatters.minutesOfDay(_start)} - '
                                      '${Formatters.minutesOfDay(_end)}',
                            selected: !_fullDay,
                            onTap: _pickTime,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text('Reason', style: section),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final (i, r)
                            in UnavailableReason.values.indexed) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: _ReasonChip(
                              reason: r,
                              selected: r == _reason,
                              onTap: () => setState(() => _reason = r),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text.rich(
                      TextSpan(
                        text: 'Add a Note ',
                        style: section,
                        children: [
                          TextSpan(
                            text: '(Optional)',
                            style: AppText.heading(
                              size: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      constraints: const BoxConstraints(minHeight: 80),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: AppDecor.cardShadows,
                      ),
                      child: TextField(
                        controller: _note,
                        minLines: 3,
                        maxLines: 5,
                        maxLength: maxUnavailableNote,
                        textCapitalization: TextCapitalization.sentences,
                        style: AppText.body(
                          size: 12,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          isCollapsed: true,
                          counterText: '',
                          border: InputBorder.none,
                          hintText:
                              'Add a note for your reference (e.g. attending '
                              'an event, vacation, etc.)',
                          hintStyle: AppText.body(
                            size: 12,
                            color: AppColors.textDisabled,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${_note.text.length}/$maxUnavailableNote',
                        style: AppText.body(
                          size: 11,
                          color: AppColors.textDisabled,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const AppIcon(
                            AppIcons.info,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'These dates and times will be marked as '
                              'unavailable, and clients will not be able to '
                              'book you during this period.',
                              style: AppText.body(
                                size: 11,
                                color: AppColors.primary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Semantics(
                      button: true,
                      label: 'Save Unavailable Time',
                      excludeSemantics: true,
                      child: Material(
                        color: AppColors.primary,
                        elevation: 6,
                        shadowColor: AppColors.primary.withValues(alpha: 0.35),
                        shape: const StadiumBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: _busy ? null : _save,
                          child: SizedBox(
                            height: 52,
                            child: Center(
                              child: _busy
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: AppColors.surface,
                                      ),
                                    )
                                  : Text(
                                      'Save Unavailable Time',
                                      style: AppText.body(
                                        size: 15,
                                        weight: FontWeight.w700,
                                        color: AppColors.surface,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final motto = AppText.heading(
      size: 12,
      weight: FontWeight.w700,
      color: AppColors.primary,
    ).copyWith(fontStyle: FontStyle.italic);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add Unavailable Time',
                style: AppText.heading(
                  size: 26,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Block dates or time slots when you are not available for '
                'bookings.',
                style: AppText.body(
                  size: 12,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 120,
          height: 90,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const AppIcon(
                AppIcons.calendar,
                size: 28,
                color: AppColors.primary,
              ),
              const SizedBox(height: 4),
              Text('Your Time', style: motto),
              Text('Your Rules', style: motto),
            ],
          ),
        ),
      ],
    );
  }
}

/// Month calendar where several days can be chosen; past days are off.
class _DatePicker extends StatelessWidget {
  const _DatePicker({
    required this.month,
    required this.today,
    required this.selected,
    required this.onMonth,
    required this.onToggle,
  });

  final DateTime month;
  final DateTime today;
  final Set<DateTime> selected;
  final ValueChanged<int> onMonth;
  final ValueChanged<DateTime> onToggle;

  @override
  Widget build(BuildContext context) {
    final canGoBack = DateTime(
      month.year,
      month.month,
    ).isAfter(DateTime(today.year, today.month));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppDecor.cardShadows,
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: canGoBack ? () => onMonth(-1) : null,
                icon: AppIcon(
                  AppIcons.chevronLeft,
                  size: 16,
                  color: canGoBack ? AppColors.primary : AppColors.textDisabled,
                ),
              ),
              Expanded(
                child: Text(
                  Formatters.monthYear(month),
                  textAlign: TextAlign.center,
                  style: AppText.heading(
                    size: 16,
                    weight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: () => onMonth(1),
                icon: const AppIcon(
                  AppIcons.chevronRight,
                  size: 16,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          WeekdayHeader(
            style: AppText.body(
              size: 11,
              weight: FontWeight.w600,
              color: AppColors.textDisabled,
            ),
          ),
          const SizedBox(height: 12),
          DayGrid(
            days: monthCells(month),
            rowGap: 6,
            cell: (d) {
              final outside = d.month != month.month;
              final past = d.isBefore(today);
              final on = selected.contains(d);
              return Semantics(
                button: true,
                enabled: !past,
                selected: on,
                label: Formatters.dateMedium(d),
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: past ? null : () => onToggle(d),
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: 40,
                    height: 36,
                    child: Center(
                      child: Container(
                        width: 32,
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: on ? AppColors.primary : null,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${d.day}',
                          style: AppText.body(
                            size: 12,
                            weight: on ? FontWeight.w700 : FontWeight.w400,
                            color: on
                                ? AppColors.surface
                                : (outside || past)
                                ? AppColors.textDisabled
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TimeOption extends StatelessWidget {
  const _TimeOption({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$title, $subtitle',
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.primaryLight : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : AppColors.textDisabled,
                      width: selected ? 5 : 1.5,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppText.body(
                          size: 13,
                          weight: FontWeight.w700,
                          color: selected
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(
                          size: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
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

class _ReasonChip extends StatelessWidget {
  const _ReasonChip({
    required this.reason,
    required this.selected,
    required this.onTap,
  });

  final UnavailableReason reason;
  final bool selected;
  final VoidCallback onTap;

  static String _icon(UnavailableReason r) => switch (r) {
    UnavailableReason.personal => AppIcons.calendar,
    UnavailableReason.travel => AppIcons.plane,
    UnavailableReason.holiday => AppIcons.gift,
    UnavailableReason.health => AppIcons.heart,
    UnavailableReason.other => AppIcons.ellipsis,
  };

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: reason.label,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.primaryLight : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
            child: Column(
              children: [
                AppIcon(_icon(reason), size: 20, color: color),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    reason.label,
                    style: AppText.body(
                      size: 11,
                      weight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: color,
                    ),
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
