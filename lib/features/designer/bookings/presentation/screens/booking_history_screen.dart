import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/widgets/tap_target.dart';
import '../../../../../core/widgets/hide_on_scroll.dart';
import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../domain/designer_booking.dart';
import '../../domain/designer_booking_repository.dart';
import '../widgets/booking_status_style.dart';

enum _Filter {
  all('All'),
  upcoming('Upcoming'),
  completed('Completed'),
  cancelled('Cancelled');

  const _Filter(this.label);

  final String label;

  bool matches(DesignerBooking b) => switch (this) {
    all => true,
    upcoming => b.status.isUpcoming,
    completed => b.status == DesignerBookingStatus.completed,
    cancelled => b.status == DesignerBookingStatus.cancelled,
  };
}

/// DESIGNER bookings tab: every client booking with filters, search and
/// totals (Figma 124:2032).
class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerBookingRepository? repository;

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  DesignerBookingRepository get _repository =>
      widget.repository ?? Services.instance.designerBookings;

  final _search = TextEditingController();
  _Filter _filter = _Filter.all;
  List<DesignerBooking> _bookings = const [];
  BookingStats? _stats;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final results = await Future.wait([
        _repository.loadBookings(),
        _repository.loadStats(),
      ]);
      if (!mounted) return;
      setState(() {
        _bookings = results[0] as List<DesignerBooking>;
        _stats = results[1] as BookingStats;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  // TODO(confirm): move search to the backend once the list is paged.
  List<DesignerBooking> get _visible {
    final q = _search.text.trim().toLowerCase();
    return _bookings.where((b) {
      if (!_filter.matches(b)) return false;
      if (q.isEmpty) return true;
      return b.serviceName.toLowerCase().contains(q) ||
          b.clientName.toLowerCase().contains(q);
    }).toList();
  }

  static Widget _padded(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: child,
  );

  Widget _results(List<DesignerBooking> visible) {
    if (_loading) return const DesignerLoading(color: AppColors.historyGreen);
    if (_failed) {
      return DesignerMessage(
        text: 'Could not load your bookings.',
        actionLabel: 'Retry',
        onAction: _load,
        color: AppColors.historyGreen,
      );
    }
    return Column(
      children: [
        if (visible.isEmpty)
          DesignerMessage(
            text: _bookings.isEmpty ? 'No bookings yet.' : 'No bookings match.',
          )
        else
          for (final b in visible) ...[
            _BookingCard(
              booking: b,
              onTap: () => context.push(AppRoutes.designerBookingDetails(b.id)),
            ),
            const SizedBox(height: 12),
          ],
        if (_stats != null) ...[
          const SizedBox(height: 4),
          _SummaryPanel(stats: _stats!),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return ColoredBox(
      color: AppColors.panelBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const HideOnScrollHeader(child: DesignerTopBar()),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.historyGreen,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(
                    top: 12,
                    bottom: designerNavClearance(context),
                  ),
                  children: [
                    _padded(
                      _Title(
                        onCalendar: () =>
                            context.push(AppRoutes.designerBookingCalendar),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Chips scroll edge to edge; they pad themselves.
                    _Filters(
                      selected: _filter,
                      onChanged: (f) => setState(() => _filter = f),
                    ),
                    const SizedBox(height: 12),
                    _padded(_SearchField(controller: _search)),
                    const SizedBox(height: 16),
                    _padded(_results(visible)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.onCalendar});

  final VoidCallback onCalendar;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Booking History',
                style: AppText.heading(
                  size: 28,
                  weight: FontWeight.w700,
                  color: AppColors.historyGreen,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'View and manage all your past and upcoming bookings.',
                style: AppText.body(
                  size: 12,
                  weight: FontWeight.w500,
                  color: AppColors.historyMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: AppColors.calendarBtn,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onCalendar,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppIcon(
                    AppIcons.calendar,
                    size: 14,
                    color: AppColors.historyGreen,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'View Calendar',
                    style: AppText.body(
                      size: 11,
                      weight: FontWeight.w600,
                      color: AppColors.historyGreen,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.selected, required this.onChanged});

  final _Filter selected;
  final ValueChanged<_Filter> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          for (final f in _Filter.values) ...[
            if (f.index > 0) const SizedBox(width: 8),
            _FilterChip(
              label: f.label,
              active: f == selected,
              onTap: () => onChanged(f),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        onTap: onTap,
        child: MinTapArea(
          minWidth: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: active ? AppColors.historyGreen : Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: active ? null : Border.all(color: AppColors.historyLine),
            ),
            child: Text(
              label,
              style: AppText.body(
                size: 12,
                weight: active ? FontWeight.w600 : FontWeight.w500,
                color: active ? Colors.white : AppColors.historyMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final style = AppText.body(size: 13, color: AppColors.historyInk);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: AppColors.historyLine),
      ),
      child: Row(
        children: [
          const AppIcon(
            AppIcons.search,
            size: 16,
            color: AppColors.historyMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              style: style,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
                hintText: 'Search bookings...',
                hintStyle: style.copyWith(color: AppColors.historyMuted),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            GestureDetector(
              onTap: controller.clear,
              child: const AppIcon(
                AppIcons.x,
                size: 16,
                color: AppColors.historyMuted,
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
    final status = booking.status;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.historyLine),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: AppImage(booking.thumbnailUrl, width: 72, height: 90),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.serviceName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.heading(
                        size: 14,
                        weight: FontWeight.w700,
                        color: AppColors.historyInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      booking.clientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 12,
                        weight: FontWeight.w500,
                        color: AppColors.historyMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _Detail(
                      icon: AppIcons.calendar,
                      text: Formatters.dateWithWeekday(booking.startAt),
                    ),
                    const SizedBox(height: 4),
                    _Detail(
                      icon: AppIcons.clock,
                      text: Formatters.timeRangeShort(
                        booking.startAt,
                        booking.endAt,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _Detail(icon: AppIcons.mapPin, text: booking.placeLabel),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: status.background,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(
                          status.icon,
                          size: 10,
                          color: status.foreground,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          status.listLabel,
                          style: AppText.body(
                            size: 10,
                            weight: FontWeight.w600,
                            color: status.foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View Details',
                        style: AppText.body(
                          size: 11,
                          weight: FontWeight.w600,
                          color: AppColors.historyGreen,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const AppIcon(
                        AppIcons.chevronRight,
                        size: 10,
                        color: AppColors.historyGreen,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.icon, required this.text});

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppIcon(icon, size: 14, color: AppColors.historyMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body(
              size: 11,
              weight: FontWeight.w500,
              color: AppColors.historyMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({required this.stats});

  final BookingStats stats;

  @override
  Widget build(BuildContext context) {
    final boxes = [
      (stats.total, 'Total', AppColors.historyGreen),
      (stats.upcoming, 'Upcoming', AppColors.upcomingText),
      (stats.completed, 'Done', AppColors.completedText),
      (stats.cancelled, 'Cancelled', AppColors.cancelledText),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.summaryBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.summaryLine),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const AppIcon(
                      AppIcons.chartColumn,
                      size: 18,
                      color: AppColors.historyGreen,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Total Bookings',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.heading(
                          size: 16,
                          weight: FontWeight.w700,
                          color: AppColors.historyGreen,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  stats.completed == 0
                      ? 'No completed bookings yet.'
                      : 'You have completed ${stats.completed} '
                            '${stats.completed == 1 ? 'booking' : 'bookings'} so far.',
                  style: AppText.body(
                    size: 10,
                    weight: FontWeight.w500,
                    color: AppColors.historyMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          for (final (value, label, color) in boxes) ...[
            if (label != 'Total') const SizedBox(width: 4),
            Container(
              width: 44,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Text(
                    Formatters.compactCount(value),
                    maxLines: 1,
                    style: AppText.body(
                      size: 12,
                      weight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: AppText.body(
                        size: 7,
                        weight: FontWeight.w600,
                        color: AppColors.historyMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
