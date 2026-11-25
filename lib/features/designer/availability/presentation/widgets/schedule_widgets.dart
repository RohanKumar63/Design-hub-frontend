import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_decor.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../domain/availability.dart';

/// Sunday-first day cells covering [month] in whole weeks (with the last
/// days of the previous month and the first of the next).
List<DateTime> monthCells(DateTime month) {
  final first = DateTime(month.year, month.month);
  final start = first.subtract(Duration(days: first.weekday % 7));
  final last = DateTime(month.year, month.month + 1, 0);
  final end = last.add(Duration(days: 6 - last.weekday % 7));
  return [
    for (
      var d = start;
      !d.isAfter(end);
      d = DateTime(d.year, d.month, d.day + 1)
    )
      d,
  ];
}

/// The Sunday-to-Saturday week containing [day].
List<DateTime> sundayWeek(DateTime day) {
  final start = dateOnly(day).subtract(Duration(days: day.weekday % 7));
  return [
    for (var i = 0; i < 7; i++)
      DateTime(start.year, start.month, start.day + i),
  ];
}

/// The Monday-to-Sunday week containing [day].
List<DateTime> mondayWeek(DateTime day) {
  final start = dateOnly(day).subtract(Duration(days: day.weekday - 1));
  return [
    for (var i = 0; i < 7; i++)
      DateTime(start.year, start.month, start.day + i),
  ];
}

const weekdayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

/// Sun … Sat header row.
class WeekdayHeader extends StatelessWidget {
  const WeekdayHeader({super.key, required this.style});

  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final d in weekdayLabels)
          Expanded(
            child: Text(d, textAlign: TextAlign.center, style: style),
          ),
      ],
    );
  }
}

/// Day cells in rows of seven; [cell] draws one day.
class DayGrid extends StatelessWidget {
  const DayGrid({
    super.key,
    required this.days,
    required this.cell,
    this.rowGap = 12,
  });

  final List<DateTime> days;
  final Widget Function(DateTime day) cell;
  final double rowGap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < days.length; i += 7) ...[
          if (i > 0) SizedBox(height: rowGap),
          Row(
            children: [
              for (final d in days.sublist(i, i + 7))
                Expanded(child: Center(child: cell(d))),
            ],
          ),
        ],
      ],
    );
  }
}

/// Pill switch from the availability design (54 wide, knob with shadow).
class PillSwitch extends StatelessWidget {
  const PillSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.height = 26,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;
  final double height;

  @override
  Widget build(BuildContext context) {
    final knob = height - 6;
    return Semantics(
      toggled: value,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 54,
          height: height,
          padding: const EdgeInsets.all(3),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: value ? AppColors.primary : AppColors.border,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            width: knob,
            height: knob,
            decoration: const BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.scrim,
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round − / + button of the steppers; `null` [onTap] = at the limit.
class StepButton extends StatelessWidget {
  const StepButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
    this.size = 25,
  });

  final String icon;
  final String label;
  final VoidCallback? onTap;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        // 40 px tap area around the small circle.
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Opacity(
            opacity: enabled ? 1 : 0.35,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: filled ? AppColors.primary : AppColors.background,
                shape: BoxShape.circle,
                border: filled ? null : Border.all(color: AppColors.border),
              ),
              child: Center(
                child: AppIcon(
                  icon,
                  size: 14,
                  color: filled ? AppColors.background : AppColors.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet to choose a start and end time. Returns minutes after
/// midnight, or `null` when cancelled. The end must be at least
/// [minSlotMinutes] after the start.
Future<({int start, int end})?> pickTimeRange(
  BuildContext context, {
  required String title,
  int start = 9 * 60,
  int end = 13 * 60,
  String confirmLabel = 'Done',
  List<(int, int)> taken = const [],
}) {
  return showModalBottomSheet<({int start, int end})>(
    context: context,
    backgroundColor: AppColors.background,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _TimeRangeSheet(
      title: title,
      start: start,
      end: end,
      confirmLabel: confirmLabel,
      taken: taken,
    ),
  );
}

class _TimeRangeSheet extends StatefulWidget {
  const _TimeRangeSheet({
    required this.title,
    required this.start,
    required this.end,
    required this.confirmLabel,
    this.taken = const [],
  });

  final String title;
  final int start;
  final int end;
  final String confirmLabel;

  /// (start, end) of the day's other slots; the new time must not overlap
  /// them.
  final List<(int, int)> taken;

  @override
  State<_TimeRangeSheet> createState() => _TimeRangeSheetState();
}

class _TimeRangeSheetState extends State<_TimeRangeSheet> {
  late int _start = widget.start;
  late int _end = widget.end;

  bool get _longEnough => _end - _start >= minSlotMinutes;

  /// The slot this range runs into, if any.
  (int, int)? get _clash {
    for (final t in widget.taken) {
      if (_start < t.$2 && t.$1 < _end) return t;
    }
    return null;
  }

  bool get _valid => _longEnough && _clash == null;

  String get _message {
    if (!_longEnough) {
      return 'End time must be at least $minSlotMinutes minutes after the '
          'start.';
    }
    final clash = _clash;
    if (clash != null) {
      return 'Overlaps your ${Formatters.minutesOfDay(clash.$1)} – '
          '${Formatters.minutesOfDay(clash.$2)} slot. Pick another time.';
    }
    return Formatters.hoursShort(Duration(minutes: _end - _start));
  }

  Future<void> _pick({required bool start}) async {
    final current = start ? _start : _end;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      helpText: start ? 'Start time' : 'End time',
    );
    if (picked == null) return;
    final minutes = picked.hour * 60 + picked.minute;
    setState(() => start ? _start = minutes : _end = minutes);
  }

  @override
  Widget build(BuildContext context) {
    Widget tile(String label, int minutes, {required bool start}) => Expanded(
      child: Semantics(
        button: true,
        label: '$label, ${Formatters.minutesOfDay(minutes)}',
        excludeSemantics: true,
        child: InkWell(
          onTap: () => _pick(start: start),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: AppDecor.cardShadows,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppText.body(size: 11, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const AppIcon(
                      AppIcons.clock,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      Formatters.minutesOfDay(minutes),
                      style: AppText.body(
                        size: 15,
                        weight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: AppText.heading(
                size: 20,
                weight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                tile('Start', _start, start: true),
                const SizedBox(width: 12),
                tile('End', _end, start: false),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _message,
              style: AppText.body(
                size: 12,
                color: _valid ? AppColors.textSecondary : AppColors.error,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                onPressed: _valid
                    ? () => Navigator.pop(context, (start: _start, end: _end))
                    : null,
                child: Text(widget.confirmLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
