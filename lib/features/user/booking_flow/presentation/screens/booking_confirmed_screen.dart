import '../../../../../app/di/services.dart';
import '../../../../../core/widgets/simple_page.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_animations.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_decor.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/calendar_launcher.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/success_tick.dart';
import '../../domain/booking_request.dart';
import '../widgets/designer_summary_card.dart';

/// Appointment Confirmed page (Figma 182:2048), opened after the user
/// confirms on the Book Appointment page. It opens with a full-screen
/// success tick ([_ConfirmIntro]) that then fades away to show the page.
class BookingConfirmedScreen extends StatefulWidget {
  const BookingConfirmedScreen({
    super.key,
    required this.request,
    this.calendar = const DeviceCalendarLauncher(),
    this.playIntro = true,
  });

  final BookingRequest request;
  final CalendarLauncher calendar;

  /// `false` opens straight on the page (no tick animation).
  final bool playIntro;

  @override
  State<BookingConfirmedScreen> createState() => _BookingConfirmedScreenState();
}

class _BookingConfirmedScreenState extends State<BookingConfirmedScreen> {
  late bool _intro = widget.playIntro;

  @override
  Widget build(BuildContext context) {
    final page = _ConfirmedPage(
      request: widget.request,
      calendar: widget.calendar,
    );
    if (!_intro) return page;
    return Stack(
      children: [
        page,
        Positioned.fill(
          child: _ConfirmIntro(onDone: () => setState(() => _intro = false)),
        ),
      ],
    );
  }
}

/// Full-screen success moment: the tick animation with "Appointment
/// confirmed", then a fade revealing the page. Tap to skip. With reduced
/// motion it is skipped.
class _ConfirmIntro extends StatefulWidget {
  const _ConfirmIntro({required this.onDone});

  final VoidCallback onDone;

  @override
  State<_ConfirmIntro> createState() => _ConfirmIntroState();
}

class _ConfirmIntroState extends State<_ConfirmIntro>
    with TickerProviderStateMixin {
  late final AnimationController _tick = AnimationController(
    vsync: this,
    duration: AppAnimations.successTick,
  );
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: AppAnimations.successFade,
    value: 1,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppAnimations.reduceMotion(context)) {
      // No animation: show the page at once.
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onDone());
      return;
    }
    _play();
  }

  Future<void> _play() async {
    try {
      // Buzz once, as the tick finishes drawing.
      var buzzed = false;
      _tick.addListener(() {
        if (!buzzed && _tick.value >= 0.55) {
          buzzed = true;
          HapticFeedback.mediumImpact();
        }
      });
      await _tick.forward().orCancel;
      await _fade.reverse().orCancel;
    } on TickerCanceled {
      return; // disposed
    }
    if (mounted) widget.onDone();
  }

  void _skip() {
    _tick.stop();
    _fade.stop();
    widget.onDone();
  }

  @override
  void dispose() {
    _tick.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = CurvedAnimation(
      parent: _tick,
      curve: const Interval(0.45, 0.75, curve: Curves.easeOut),
    );
    return Semantics(
      liveRegion: true,
      label: 'Appointment confirmed',
      button: true,
      onTapHint: 'show details',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _skip,
        behavior: HitTestBehavior.opaque,
        child: FadeTransition(
          opacity: _fade,
          child: ColoredBox(
            color: AppColors.background,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SuccessTick(progress: _tick, size: 112),
                  FadeTransition(
                    opacity: label,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, 0.4),
                        end: Offset.zero,
                      ).animate(label),
                      child: Text(
                        'Appointment confirmed',
                        style: AppText.heading(
                          size: 24,
                          weight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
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

/// The confirmed page itself.
class _ConfirmedPage extends StatelessWidget {
  const _ConfirmedPage({required this.request, required this.calendar});

  final BookingRequest request;
  final CalendarLauncher calendar;

  /// The appointment as a calendar event: when, where and what for.
  CalendarEntry get _calendarEntry {
    final r = request;
    final day = DateTime(r.date.year, r.date.month, r.date.day);
    final service = r.service?.title;
    return CalendarEntry(
      title: service == null
          ? 'Appointment at ${r.designer.name}'
          : '$service at ${r.designer.name}',
      start: day.add(r.slot.start),
      end: day.add(r.slot.end),
      location: r.designer.address,
      notes: r.note,
    );
  }

  Future<void> _addToCalendar(BuildContext context) async {
    final opened = await calendar.add(_calendarEntry);
    if (!opened && context.mounted) {
      _message(context, 'Could not open your calendar.');
    }
  }

  void _message(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final r = request;
    final designer = r.designer;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  _TopIcon(
                    icon: AppIcons.chevronLeft,
                    label: 'Back',
                    onTap: () => context.canPop()
                        ? context.pop()
                        : context.go(AppRoutes.designerProfile(designer.id)),
                  ),
                  const Spacer(),
                  _TopIcon(
                    icon: AppIcons.house,
                    label: 'Home',
                    onTap: () => context.go(AppRoutes.home),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: _SuccessMark()),
                    const SizedBox(height: 12),
                    Text(
                      'Appointment Confirmed!',
                      textAlign: TextAlign.center,
                      style: AppText.heading(
                        size: 26,
                        weight: FontWeight.w600,
                        color: AppColors.primary,
                        height: 34 / 26,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Your appointment has been successfully booked\n'
                      'at ${designer.name}.',
                      textAlign: TextAlign.center,
                      style: AppText.body(
                        size: 13,
                        color: AppColors.textSecondary,
                        height: 20 / 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    DesignerSummaryCard(
                      profile: designer,
                      height: 84,
                      logoSize: 58,
                      imageWidth: 116,
                      showDistance: false,
                    ),
                    const SizedBox(height: 12),
                    _DetailsCard(request: r),
                    const SizedBox(height: 12),
                    _HelpLink(onTap: () => context.go(AppRoutes.bookings)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                bottomInset > 16 ? bottomInset : 16,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _ActionButton(
                      label: 'Get Directions',
                      icon: AppIcons.navigation,
                      filled: false,
                      onTap: () async {
                        final ok = await Services.instance.maps.directions(
                          request.designer.place,
                        );
                        if (!ok && context.mounted) {
                          showPageToast(context, 'Could not open Google Maps.');
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ActionButton(
                      label: 'Add to Calendar',
                      icon: AppIcons.calendar,
                      filled: true,
                      onTap: () => _addToCalendar(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopIcon extends StatelessWidget {
  const _TopIcon({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: AppIcon(icon, size: 26, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}

/// Check badge with four gold sparkles around it.
class _SuccessMark extends StatelessWidget {
  const _SuccessMark();

  @override
  Widget build(BuildContext context) {
    Widget sparkle(String n, double left, double top, double size) =>
        Positioned(
          left: left,
          top: top,
          child: SvgPicture.asset(
            'assets/icons/booking_sparkle_$n.svg',
            width: size,
            height: size,
          ),
        );
    return SizedBox(
      width: 170,
      height: 84,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 44,
            top: 0,
            child: Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: SvgPicture.asset(
                'assets/icons/booking_check.svg',
                width: 44,
                height: 44,
              ),
            ),
          ),
          sparkle('1', 52, 6, 12),
          sparkle('2', 150, 20, 20),
          sparkle('3', 6, 40, 22),
          sparkle('4', 158, 58, 12),
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.request});

  final BookingRequest request;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final rows = <(String, String, String)>[
      (AppIcons.calendar, 'Date', Formatters.dateLong(r.date)),
      (
        AppIcons.clock,
        'Time',
        Formatters.slotRangeLong(r.slot.start, r.slot.end),
      ),
      if (r.service != null)
        (AppIcons.categoryHanger, 'New Arrival', r.service!.title),
      (AppIcons.mapPin, 'Store Address', r.designer.address),
      if (r.note.isNotEmpty) (AppIcons.fileText, 'Special Request', r.note),
    ];
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppDecor.cardShadows,
      ),
      child: Column(
        children: [
          for (final (i, row) in rows.indexed)
            _DetailRow(
              icon: row.$1,
              label: row.$2,
              value: row.$3,
              last: i == rows.length - 1,
            ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.last,
  });

  final String icon;
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: AppIcon(icon, size: 22, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppText.body(
                    size: 12,
                    color: AppColors.textBody,
                    height: 16 / 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w500,
                    color: AppColors.primary,
                    height: 20 / 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpLink extends StatelessWidget {
  const _HelpLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(15, 12, 15, 15),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: AppDecor.cardShadows,
          ),
          child: Row(
            children: [
              SvgPicture.asset(
                'assets/icons/headset.svg',
                width: 28,
                height: 28,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Need Help?',
                      style: AppText.body(
                        size: 13,
                        weight: FontWeight.w500,
                        color: AppColors.primary,
                        height: 18 / 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'See this appointment any time in your bookings.',
                      style: AppText.body(
                        size: 11,
                        color: AppColors.textSecondary,
                        height: 15 / 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              AppIcon(
                AppIcons.chevronRight,
                size: 18,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final String icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = filled ? AppColors.background : AppColors.primary;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? AppColors.primary : AppColors.background,
            borderRadius: BorderRadius.circular(12),
            border: filled ? null : Border.all(color: AppColors.primary),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(icon, size: 18, color: color),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w600,
                    color: color,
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
