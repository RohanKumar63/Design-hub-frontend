import '../../../../../app/di/services.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../designer_profile/domain/designer_profile.dart';
import '../../../designer_profile/domain/designer_repository.dart';
import '../../domain/availability_repository.dart';
import '../../domain/booking_request.dart';
import '../widgets/designer_summary_card.dart';

/// Book Appointment page (Figma 182:1837): pick a service, date and time,
/// then confirm. Confirming opens the Appointment Confirmed page.
class BookAppointmentScreen extends StatefulWidget {
  const BookAppointmentScreen({
    super.key,
    required this.designerId,
    this.initialServiceId,
    this.designerRepository,
    this.availabilityRepository,
  });

  final String designerId;

  /// Service to pre-select (e.g. from the service popup's Book Now).
  /// Unknown or `null` → the first service.
  final String? initialServiceId;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerRepository? designerRepository;

  /// `null` = the app-wide one from [Services] (mock or API).
  final AvailabilityRepository? availabilityRepository;

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  DesignerRepository get _designerRepository =>
      widget.designerRepository ?? Services.instance.designers;
  AvailabilityRepository get _availabilityRepository =>
      widget.availabilityRepository ?? Services.instance.availability;

  static final DateTime _today = _dateOnly(DateTime.now());

  late Future<DesignerProfile> _profile = _loadProfile();
  late Future<List<AppointmentSlot>> _slots = _loadSlots();
  final _note = TextEditingController();

  int _serviceIndex = 0;
  DateTime _date = _today;
  late DateTime _weekStart = _sundayOf(_today);
  AppointmentSlot? _slot;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Weeks run Sunday to Saturday (Figma).
  static DateTime _sundayOf(DateTime d) =>
      _dateOnly(d).subtract(Duration(days: d.weekday % 7));

  Future<DesignerProfile> _loadProfile() async {
    final profile = await _designerRepository.loadProfile(widget.designerId);
    final picked = profile.services.indexWhere(
      (s) => s.id == widget.initialServiceId,
    );
    if (picked >= 0) _serviceIndex = picked;
    return profile;
  }

  Future<List<AppointmentSlot>> _loadSlots() =>
      _availabilityRepository.loadSlots(widget.designerId, _date);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _retry() => setState(() {
    _profile = _loadProfile();
    _slots = _loadSlots();
  });

  void _pickDate(DateTime d) => setState(() {
    _date = d;
    _slot = null;
    _slots = _loadSlots();
  });

  void _shiftWeek(int weeks) => setState(() {
    _weekStart = _weekStart.add(Duration(days: 7 * weeks));
  });

  void _back() => context.canPop()
      ? context.pop()
      : context.go(AppRoutes.designerProfile(widget.designerId));

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _confirm(DesignerProfile profile) {
    final slot = _slot;
    if (slot == null) {
      _message('Please select a time slot');
      return;
    }
    final services = profile.services;
    // TODO(confirm): create the booking through the API before navigating.
    context.pushReplacement(
      AppRoutes.bookingConfirmed(widget.designerId),
      extra: BookingRequest(
        designer: profile,
        service: services.isEmpty ? null : services[_serviceIndex],
        date: _date,
        slot: slot,
        note: _note.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.springWood,
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<DesignerProfile>(
          future: _profile,
          builder: (context, snapshot) {
            final profile = snapshot.data;
            return Column(
              children: [
                _Header(
                  subtitle: profile == null
                      ? null
                      : 'Schedule your visit at ${profile.name}',
                  onBack: _back,
                ),
                Expanded(
                  child: switch (snapshot.connectionState) {
                    ConnectionState.done when snapshot.hasError => _ErrorState(
                      onRetry: _retry,
                    ),
                    ConnectionState.done => _Form(
                      profile: profile!,
                      serviceIndex: _serviceIndex,
                      onService: (i) => setState(() => _serviceIndex = i),
                      date: _date,
                      weekStart: _weekStart,
                      canGoBackAWeek: _weekStart.isAfter(_sundayOf(_today)),
                      onPrevWeek: () => _shiftWeek(-1),
                      onNextWeek: () => _shiftWeek(1),
                      onDate: _pickDate,
                      today: _today,
                      slots: _slots,
                      slot: _slot,
                      onSlot: (s) => setState(() => _slot = s),
                      note: _note,
                      onViewAll: () => _message('All services coming soon'),
                    ),
                    _ => const _LoadingState(),
                  },
                ),
                _Footer(
                  // TODO(confirm): open maps with the store address.
                  onDirections: () => _message('Directions coming soon'),
                  onConfirm: profile == null ? null : () => _confirm(profile),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.subtitle, required this.onBack});

  final String? subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            left: 0,
            top: 0,
            child: Semantics(
              button: true,
              label: 'Back',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onBack,
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: AppIcon(
                      AppIcons.chevronLeft,
                      size: 26,
                      color: AppColors.bush,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 44),
            child: Column(
              children: [
                Text(
                  'Book Appointment',
                  textAlign: TextAlign.center,
                  style: AppText.heading(
                    size: 22,
                    weight: FontWeight.w600,
                    color: AppColors.greenInk,
                    height: 30 / 22,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle ?? '',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 12,
                    color: AppColors.stormDust,
                    height: 16 / 12,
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

class _Form extends StatelessWidget {
  const _Form({
    required this.profile,
    required this.serviceIndex,
    required this.onService,
    required this.date,
    required this.weekStart,
    required this.canGoBackAWeek,
    required this.onPrevWeek,
    required this.onNextWeek,
    required this.onDate,
    required this.today,
    required this.slots,
    required this.slot,
    required this.onSlot,
    required this.note,
    required this.onViewAll,
  });

  final DesignerProfile profile;
  final int serviceIndex;
  final ValueChanged<int> onService;
  final DateTime date;
  final DateTime weekStart;
  final bool canGoBackAWeek;
  final VoidCallback onPrevWeek;
  final VoidCallback onNextWeek;
  final ValueChanged<DateTime> onDate;
  final DateTime today;
  final Future<List<AppointmentSlot>> slots;
  final AppointmentSlot? slot;
  final ValueChanged<AppointmentSlot> onSlot;
  final TextEditingController note;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final services = profile.services;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DesignerSummaryCard(profile: profile),
          if (services.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _SectionTitle('Select Service')),
                Semantics(
                  button: true,
                  child: GestureDetector(
                    onTap: onViewAll,
                    behavior: HitTestBehavior.opaque,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'View All',
                            style: AppText.body(
                              size: 12,
                              weight: FontWeight.w500,
                              color: AppColors.greenInk,
                            ),
                          ),
                          const SizedBox(width: 2),
                          AppIcon(
                            AppIcons.chevronRight,
                            size: 14,
                            color: AppColors.greenInk,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(
              height: 120,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                // Bleed to the screen edge like the Figma carousel.
                clipBehavior: Clip.none,
                itemCount: services.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => _ServiceCard(
                  service: services[i],
                  selected: i == serviceIndex,
                  onTap: () => onService(i),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Divider(
              height: 0.5,
              thickness: 0.5,
              color: AppColors.dividerSand,
            ),
          ],
          const SizedBox(height: 12),
          const _SectionTitle('Select Date'),
          const SizedBox(height: 4),
          _MonthRow(
            month: weekStart,
            canGoBack: canGoBackAWeek,
            onPrev: onPrevWeek,
            onNext: onNextWeek,
          ),
          _WeekStrip(
            weekStart: weekStart,
            selected: date,
            today: today,
            onDate: onDate,
          ),
          const SizedBox(height: 12),
          const _SectionTitle('Select Time'),
          const SizedBox(height: 10),
          _TimeSlots(slots: slots, selected: slot, onSelected: onSlot),
          const SizedBox(height: 12),
          const _SectionTitle('Additional Information'),
          const SizedBox(height: 10),
          _NoteField(controller: note),
          const SizedBox(height: 12),
          const _InfoBanner(),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.heading(
        size: 20,
        weight: FontWeight.w600,
        color: AppColors.greenInk,
        height: 26 / 20,
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.service,
    required this.selected,
    required this.onTap,
  });

  final DesignerService service;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 96,
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.vistaWhite : AppColors.cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.bush : AppColors.borderSand,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: AppImage(
                  service.imageUrl,
                  height: 66,
                  width: double.infinity,
                  semanticLabel: service.title,
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    service.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      size: 11,
                      color: AppColors.heavyMetal,
                      height: 14 / 11,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthRow extends StatelessWidget {
  const _MonthRow({
    required this.month,
    required this.canGoBack,
    required this.onPrev,
    required this.onNext,
  });

  final DateTime month;
  final bool canGoBack;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            Formatters.monthYear(month),
            style: AppText.body(
              size: 14,
              weight: FontWeight.w500,
              color: AppColors.greenInk,
            ),
          ),
        ),
        _ArrowButton(
          icon: AppIcons.chevronLeft,
          label: 'Previous week',
          onTap: canGoBack ? onPrev : null,
        ),
        _ArrowButton(
          icon: AppIcons.chevronRight,
          label: 'Next week',
          onTap: onNext,
        ),
      ],
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: AppIcon(
              icon,
              size: 18,
              color: onTap == null
                  ? AppColors.greenInk.withValues(alpha: 0.3)
                  : AppColors.greenInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.weekStart,
    required this.selected,
    required this.today,
    required this.onDate,
  });

  final DateTime weekStart;
  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onDate;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: _DayCell(
              date: weekStart.add(Duration(days: i)),
              selected: weekStart.add(Duration(days: i)) == selected,
              enabled: !weekStart.add(Duration(days: i)).isBefore(today),
              onTap: onDate,
            ),
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final bool enabled;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final fade = enabled ? 1.0 : 0.35;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: Formatters.dateLong(date),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: enabled ? () => onTap(date) : null,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Opacity(
            opacity: fade,
            child: Column(
              children: [
                Text(
                  Formatters.weekdayShort(date),
                  style: AppText.body(
                    size: 11,
                    color: AppColors.fuscous,
                    height: 14 / 11,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.bush : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${date.day}',
                    style: AppText.body(
                      size: 14,
                      weight: FontWeight.w500,
                      color: selected ? AppColors.paper : AppColors.heavyMetal,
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

class _TimeSlots extends StatelessWidget {
  const _TimeSlots({
    required this.slots,
    required this.selected,
    required this.onSelected,
  });

  final Future<List<AppointmentSlot>> slots;
  final AppointmentSlot? selected;
  final ValueChanged<AppointmentSlot> onSelected;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<AppointmentSlot>>(
      future: slots,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 44,
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.bush,
                ),
              ),
            ),
          );
        }
        final muted = AppText.body(size: 12, color: AppColors.boulder);
        if (snapshot.hasError) {
          return Text('Could not load time slots.', style: muted);
        }
        final list = snapshot.requireData;
        if (list.isEmpty) {
          return Text('No slots available on this day.', style: muted);
        }
        return Wrap(
          spacing: 11,
          runSpacing: 12,
          children: [
            for (final s in list)
              _SlotChip(
                label: Formatters.slotRange(s.start, s.end),
                selected: s == selected,
                onTap: () => onSelected(s),
              ),
          ],
        );
      },
    );
  }
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 115,
          height: 44,
          alignment: Alignment.center,
          // Keeps a long range off the border when it is scaled to fit.
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? AppColors.bush : AppColors.vistaWhite,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.bush : AppColors.satinLinen,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: AppText.body(
                size: 12,
                weight: FontWeight.w500,
                color: selected ? AppColors.paper : AppColors.heavyMetal,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteField extends StatelessWidget {
  const _NoteField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      minLines: 1,
      maxLines: 4,
      textCapitalization: TextCapitalization.sentences,
      style: AppText.body(size: 12, color: AppColors.heavyMetal),
      cursorColor: AppColors.bush,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: AppColors.vistaWhite,
        hintText: 'Add any special requests (optional)...',
        hintStyle: AppText.body(size: 12, color: AppColors.boulder),
        contentPadding: const EdgeInsets.all(12),
        enabledBorder: _border(AppColors.satinLinen),
        focusedBorder: _border(AppColors.bush),
      ),
    );
  }

  static OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: color),
  );
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.grayNurse,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          AppIcon(AppIcons.calendar, size: 20, color: AppColors.bush),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              // The design reads "confirmed via and Email" (a word is missing).
              'Your appointment will be confirmed by email.',
              style: AppText.body(
                size: 11,
                color: AppColors.greenInk,
                height: 15 / 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.onDirections, required this.onConfirm});

  final VoidCallback onDirections;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        bottomInset > 30 ? bottomInset : 30,
      ),
      decoration: const BoxDecoration(
        color: AppColors.vistaWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Row(
        children: [
          _ActionButton(
            label: 'Get Directions',
            icon: AppIcons.navigation,
            filled: false,
            onTap: onDirections,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ActionButton(
              label: 'Confirm Appointment',
              icon: AppIcons.calendar,
              filled: true,
              onTap: onConfirm,
            ),
          ),
        ],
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
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = filled ? AppColors.paper : AppColors.bush;
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? AppColors.bush : AppColors.paper,
            borderRadius: BorderRadius.circular(12),
            border: filled ? null : Border.all(color: AppColors.bush),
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

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator(color: AppColors.bush));
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Text(
            'Something went wrong.',
            style: AppText.body(size: 14, color: AppColors.taupe),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'Retry',
              style: AppText.body(
                size: 14,
                weight: FontWeight.w600,
                color: AppColors.goldBright,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
