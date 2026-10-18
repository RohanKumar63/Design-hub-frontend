import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/contact_launcher.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../domain/booking.dart';
import '../../domain/booking_repository.dart';

/// USER: Bookings → View Details. Everything about one appointment, with
/// Get Directions (Google Maps), call / email the designer and open the
/// store. No cancel or reschedule on the user side.
class UserBookingDetailsScreen extends StatefulWidget {
  const UserBookingDetailsScreen({
    super.key,
    required this.bookingId,
    this.repository,
    this.contacts = const UrlContactLauncher(),
  });

  final String bookingId;

  /// `null` = the app-wide one from [Services].
  final BookingRepository? repository;
  final ContactLauncher contacts;

  @override
  State<UserBookingDetailsScreen> createState() =>
      _UserBookingDetailsScreenState();
}

class _UserBookingDetailsScreenState extends State<UserBookingDetailsScreen> {
  BookingRepository get _repo =>
      widget.repository ?? Services.instance.bookings;

  late Future<Booking?> _booking = _repo.loadBooking(widget.bookingId);

  Future<void> _directions(Booking b) async {
    final ok = await Services.instance.maps.directions(b.place);
    if (!ok && mounted) showPageToast(context, 'Could not open Google Maps.');
  }

  Future<void> _call(String phone) async {
    if (!await widget.contacts.call(phone) && mounted) {
      showPageToast(context, 'No phone app found. Number: $phone');
    }
  }

  Future<void> _email(String email, Booking b) async {
    final ok = await widget.contacts.email(
      email,
      subject: 'Booking on ${Formatters.dateMedium(b.startAt)}',
    );
    if (!ok && mounted) showPageToast(context, 'No mail app found: $email');
  }

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Booking Details',
      subtitle: 'Your appointment and how to get there.',
      children: [
        AsyncView<Booking?>(
          future: _booking,
          onRetry: () =>
              setState(() => _booking = _repo.loadBooking(widget.bookingId)),
          isEmpty: (b) => b == null,
          emptyMessage: 'This booking no longer exists.',
          errorMessage: 'Could not load this booking.',
          builder: (context, booking) {
            final b = booking!;
            final upcoming = b.status.isUpcoming;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageCard(
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AppImage(b.thumbnailUrl, width: 72, height: 72),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _StatusChip(status: b.status),
                            const SizedBox(height: 6),
                            Text(
                              b.designerName,
                              style: AppText.heading(
                                size: 18,
                                weight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              b.specialties.join(' · '),
                              style: AppText.body(
                                size: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                PageCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(
                    children: [
                      if (b.serviceTitle != null)
                        InfoRow(
                          icon: AppIcons.scissors,
                          title: b.serviceTitle!,
                          detail: b.price == null
                              ? null
                              : 'From ${Formatters.rupees(b.price!)} · paid '
                                    'at the studio',
                        ),
                      InfoRow(
                        icon: AppIcons.calendar,
                        title: Formatters.dateWithWeekday(
                          b.startAt,
                          longWeekday: true,
                        ),
                        detail: Formatters.timeRangeWithDuration(
                          b.startAt,
                          b.endAt,
                        ),
                      ),
                      InfoRow(
                        icon: AppIcons.mapPin,
                        title: 'Studio address',
                        detail: b.address ?? b.location,
                      ),
                      if (b.note.isNotEmpty)
                        InfoRow(
                          icon: AppIcons.stickyNote,
                          title: 'Your note',
                          detail: b.note,
                        ),
                      if (b.bookedAt != null)
                        InfoRow(
                          icon: AppIcons.clock,
                          title: 'Booked on',
                          detail: Formatters.dateMedium(b.bookedAt!),
                        ),
                    ],
                  ),
                ),
                if (upcoming) ...[
                  PageButton(
                    label: 'Get Directions',
                    icon: AppIcons.navigation,
                    onPressed: () => _directions(b),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    if (b.designerPhone != null)
                      Expanded(
                        child: PageButton(
                          label: 'Call',
                          icon: AppIcons.phone,
                          outlined: true,
                          onPressed: () => _call(b.designerPhone!),
                        ),
                      ),
                    if (b.designerPhone != null && b.designerEmail != null)
                      const SizedBox(width: 10),
                    if (b.designerEmail != null)
                      Expanded(
                        child: PageButton(
                          label: 'Email',
                          icon: AppIcons.mail,
                          outlined: true,
                          onPressed: () => _email(b.designerEmail!, b),
                        ),
                      ),
                  ],
                ),
                if (b.designerId != null) ...[
                  const SizedBox(height: 10),
                  PageButton(
                    label: upcoming ? 'View store' : 'Book again',
                    icon: upcoming ? AppIcons.store : AppIcons.calendar,
                    outlined: true,
                    onPressed: () => context.push(
                      upcoming
                          ? AppRoutes.designerProfile(b.designerId!)
                          : AppRoutes.bookAppointment(b.designerId!),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      BookingStatus.confirmed => (AppColors.successBg, AppColors.success),
      BookingStatus.requested => (AppColors.warningBg, AppColors.warningText),
      BookingStatus.completed => (AppColors.infoBg, AppColors.info),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: AppText.body(size: 11, weight: FontWeight.w600, color: fg),
      ),
    );
  }
}
