import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/contact_launcher.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../domain/designer_booking.dart';
import '../../domain/designer_booking_repository.dart';
import '../widgets/booking_status_style.dart';

/// DESIGNER: one client booking (Figma 125:5). Opened from the dashboard or
/// the booking history; the id comes from the route.
class BookingDetailsScreen extends StatefulWidget {
  const BookingDetailsScreen({
    super.key,
    required this.bookingId,
    this.repository,
    this.contacts = const UrlContactLauncher(),
  });

  final String bookingId;

  /// Opens the dialer / mail app for the client's contact details.
  final ContactLauncher contacts;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerBookingRepository? repository;

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  DesignerBookingRepository get _repository =>
      widget.repository ?? Services.instance.designerBookings;

  late Future<DesignerBooking?> _booking = _fetch();

  Future<DesignerBooking?> _fetch() =>
      _repository.loadBooking(widget.bookingId);

  void _retry() => setState(() => _booking = _fetch());

  Future<void> _call(String phone) async {
    if (!await widget.contacts.call(phone) && mounted) {
      _toast('No phone app found. Number: $phone');
    }
  }

  Future<void> _email(String email, DesignerBooking b) async {
    final ok = await widget.contacts.email(
      email,
      subject: '${b.serviceName} on ${Formatters.dateMedium(b.startAt)}',
    );
    if (!ok && mounted) _toast('No mail app found: $email');
  }

  void _toast(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.designerBookings);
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
              leading: DesignerBackLink(onTap: _back),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              avatarSize: 32,
            ),
            Expanded(
              child: FutureBuilder<DesignerBooking?>(
                future: _booking,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const DesignerLoading(color: AppColors.primary);
                  }
                  if (snapshot.hasError) {
                    return DesignerMessage(
                      text: 'Could not load this booking.',
                      actionLabel: 'Retry',
                      onAction: _retry,
                      color: AppColors.primary,
                    );
                  }
                  final booking = snapshot.data;
                  if (booking == null) {
                    return DesignerMessage(
                      text: 'This booking no longer exists.',
                      actionLabel: 'Back',
                      onAction: _back,
                      color: AppColors.primary,
                    );
                  }
                  return ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      16,
                      16,
                      designerNavClearance(context),
                    ),
                    children: [
                      _TitleBlock(booking: booking),
                      const SizedBox(height: 16),
                      _ClientCard(
                        booking: booking,
                        onViewProfile: () => context.push(
                          AppRoutes.designerClient(booking.clientName),
                        ),
                        onCall: _call,
                        onEmail: (email) => _email(email, booking),
                      ),
                      const SizedBox(height: 16),
                      _DetailsCard(booking: booking),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.booking});

  final DesignerBooking booking;

  @override
  Widget build(BuildContext context) {
    final status = booking.status;
    final fg = status.detailForeground;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Booking Details',
                style: AppText.heading(
                  size: 28,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: status.detailBackground,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(status.detailIcon, size: 14, color: fg),
                  const SizedBox(width: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        status.label,
                        style: AppText.body(
                          size: 11,
                          weight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Booked on ${Formatters.dateMedium(booking.bookedAt)}',
                        style: AppText.body(
                          size: 8,
                          weight: FontWeight.w500,
                          color: fg,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'View and manage your ${status.label.toLowerCase()} booking.',
          style: AppText.body(size: 13, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    required this.gap,
    required this.child,
  });

  final String title;
  final String? actionLabel;
  final String? actionIcon;
  final VoidCallback? onAction;
  final double gap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.background),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (onAction != null) ...[
                const SizedBox(width: 8),
                Material(
                  color: AppColors.background,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: AppColors.surfaceVariant),
                  ),
                  child: InkWell(
                    onTap: onAction,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIcon(
                            actionIcon!,
                            size: 13,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            actionLabel!,
                            style: AppText.body(
                              size: 11,
                              weight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: gap),
          child,
        ],
      ),
    );
  }
}

class _ClientCard extends StatelessWidget {
  const _ClientCard({
    required this.booking,
    required this.onViewProfile,
    required this.onCall,
    required this.onEmail,
  });

  final DesignerBooking booking;
  final VoidCallback onViewProfile;
  final ValueChanged<String> onCall;
  final ValueChanged<String> onEmail;

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'Client Information',
      actionLabel: 'View Profile',
      actionIcon: AppIcons.user,
      onAction: onViewProfile,
      gap: 12,
      child: Row(
        children: [
          ClipOval(
            child: AppImage(
              booking.clientAvatarUrl,
              width: 48,
              height: 48,
              semanticLabel: booking.clientName,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      booking.clientName,
                      style: AppText.body(
                        size: 15,
                        weight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (booking.isReturningClient)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.successBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Returning Client',
                          style: AppText.body(
                            size: 10,
                            weight: FontWeight.w600,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                  ],
                ),
                if (booking.clientPhone?.isNotEmpty ?? false) ...[
                  const SizedBox(height: 2),
                  _Contact(
                    icon: AppIcons.phone,
                    text: booking.clientPhone!,
                    action: 'Call',
                    semantics: 'Call ${booking.clientName}',
                    onTap: () => onCall(booking.clientPhone!),
                  ),
                ],
                if (booking.clientEmail?.isNotEmpty ?? false)
                  _Contact(
                    icon: AppIcons.mail,
                    text: booking.clientEmail!,
                    action: 'Email',
                    semantics: 'Email ${booking.clientName}',
                    onTap: () => onEmail(booking.clientEmail!),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A client contact line: icon, value and a small action pill. The whole
/// line is the 48 px tap target (Call → dialer, Email → mail app).
class _Contact extends StatelessWidget {
  const _Contact({
    required this.icon,
    required this.text,
    required this.action,
    required this.semantics,
    required this.onTap,
  });

  final String icon;
  final String text;
  final String action;
  final String semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$semantics, $text',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              AppIcon(icon, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  action,
                  style: AppText.body(
                    size: 11,
                    weight: FontWeight.w600,
                    color: AppColors.primary,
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

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.booking});

  final DesignerBooking booking;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final place = [
      b.mode.detailLabel,
      if (b.mode == BookingMode.studioVisit && (b.address?.isNotEmpty ?? false))
        b.address!,
    ].join('\n');
    final rows = <Widget>[
      _Row(
        icon: AppIcons.star,
        tint: AppColors.error,
        bg: AppColors.errorBg,
        label: 'New Arrival',
        value: b.serviceName,
      ),
      _Row(
        icon: AppIcons.calendar,
        tint: AppColors.success,
        bg: AppColors.successBg,
        label: 'Date',
        value: Formatters.dateWithWeekday(b.startAt, longWeekday: true),
      ),
      _Row(
        icon: AppIcons.clock,
        tint: AppColors.info,
        bg: AppColors.infoBg,
        label: 'Time',
        value: Formatters.timeRangeWithDuration(b.startAt, b.endAt),
      ),
      _Row(
        icon: AppIcons.mapPin,
        tint: AppColors.info,
        bg: AppColors.infoBg,
        label: 'Mode',
        value: place,
      ),
      if (b.specialRequests?.trim().isNotEmpty ?? false)
        _Row(
          icon: AppIcons.messageSquare,
          tint: AppColors.accent,
          bg: AppColors.accentBg,
          label: 'Special Requests',
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.accentBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '"${b.specialRequests!.trim()}"',
              style: AppText.body(
                size: 12,
                color: AppColors.accentText,
                height: 1.4,
              ).copyWith(fontStyle: FontStyle.italic),
            ),
          ),
        ),
      if (b.peopleCount != null)
        _Row(
          icon: AppIcons.users,
          tint: AppColors.success,
          bg: AppColors.successBg,
          label: 'Number of People',
          value: '${b.peopleCount}',
        ),
      if (b.occasion?.isNotEmpty ?? false)
        _Row(
          icon: AppIcons.tag,
          tint: AppColors.success,
          bg: AppColors.successBg,
          label: 'Occasion',
          value: b.occasion!,
        ),
    ];
    return _Card(
      title: 'Booking Details',
      gap: 16,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.tint,
    required this.bg,
    required this.label,
    this.value,
    this.child,
  });

  final String icon;
  final Color tint;
  final Color bg;
  final String label;
  final String? value;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: Center(child: AppIcon(icon, size: 18, color: tint)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: AppText.body(
                  size: 11,
                  weight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              SizedBox(height: child != null ? 4 : 2),
              child ??
                  Text(
                    value ?? '',
                    style: AppText.body(
                      size: 13,
                      weight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}
