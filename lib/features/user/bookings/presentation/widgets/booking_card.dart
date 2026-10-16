import 'package:flutter/material.dart';

import '../../../../../core/widgets/soon_badge.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/booking.dart';

/// Bookings list card. Upcoming bookings get View Details; finished ones
/// get Book Again.
class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    this.onViewDetails,
    this.onBookAgain,
  });

  final Booking booking;

  final VoidCallback? onViewDetails;
  final VoidCallback? onBookAgain;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AppImage(
                  booking.thumbnailUrl,
                  width: 84,
                  height: 84,
                  semanticLabel: booking.designerName,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(child: _Info(booking: booking)),
            ],
          ),
          const SizedBox(height: 16),
          if (booking.status.isUpcoming)
            Align(
              alignment: Alignment.centerRight,
              child: _ActionButton(
                label: 'View Details',
                soon: true,
                horizontalPadding: 20,
                onTap: onViewDetails,
              ),
            )
          else
            Align(
              alignment: Alignment.centerRight,
              child: _ActionButton(
                label: 'Book Again',
                horizontalPadding: 20,
                onTap: onBookAgain,
              ),
            ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                booking.designerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.heading(
                  size: 18,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            _StatusBadge(status: booking.status),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          booking.specialties.join(' • '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppText.body(size: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        _MetaRow(
          icon: AppIcons.calendar,
          text: Formatters.date(booking.startAt),
        ),
        const SizedBox(height: 4),
        _MetaRow(
          icon: AppIcons.clock,
          text: Formatters.timeRange(booking.startAt, booking.endAt),
        ),
        const SizedBox(height: 4),
        _MetaRow(icon: AppIcons.mapPin, text: booking.location),
      ],
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});

  final String icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppIcon(icon, size: 13, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body(size: 12, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.successBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: AppText.body(
          size: 11,
          weight: FontWeight.w600,
          color: AppColors.success,
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.onTap,
    this.horizontalPadding = 0,
    this.soon = false,
  });

  /// Feature not built yet: shows a "Soon" tag.
  final bool soon;

  final String label;
  final VoidCallback? onTap;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(10);
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: shape,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: shape,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Center(
              widthFactor: horizontalPadding > 0 ? 1 : null,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: AppText.body(
                      size: 13,
                      weight: FontWeight.w600,
                      color: AppColors.surface,
                    ),
                  ),
                  if (soon) ...[
                    const SizedBox(width: 6),
                    const SoonBadge(onDark: true),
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
