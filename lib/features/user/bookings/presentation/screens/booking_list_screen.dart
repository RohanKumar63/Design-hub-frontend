import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../../../../core/widgets/state_views.dart';
import '../../domain/booking.dart';
import '../../domain/booking_repository.dart';
import '../widgets/booking_card.dart';

/// Which bookings a "See all" page lists.
enum BookingListKind {
  upcoming(
    'Upcoming Bookings',
    'Your next appointments, soonest first.',
    'No upcoming bookings',
  ),
  past(
    'Past Bookings',
    'Appointments you have been to, newest first.',
    'No past bookings',
  );

  const BookingListKind(this.title, this.subtitle, this.empty);

  final String title;
  final String subtitle;
  final String empty;
}

/// Bookings tab → "See all": every upcoming or every past booking.
class BookingListScreen extends StatefulWidget {
  const BookingListScreen({super.key, required this.kind, this.repository});

  final BookingListKind kind;

  /// `null` = the app-wide one from [Services].
  final BookingRepository? repository;

  @override
  State<BookingListScreen> createState() => _BookingListScreenState();
}

class _BookingListScreenState extends State<BookingListScreen> {
  BookingRepository get _repo =>
      widget.repository ?? Services.instance.bookings;

  late Future<List<Booking>> _items = _load();

  Future<List<Booking>> _load() async {
    final all = await _repo.loadBookings();
    final upcoming = widget.kind == BookingListKind.upcoming;
    final list = all
        .where(
          (b) => upcoming
              ? b.status.isUpcoming
              : b.status == BookingStatus.completed,
        )
        .toList();
    // Upcoming: soonest first. Past: most recent first.
    list.sort(
      (a, b) => upcoming
          ? a.startAt.compareTo(b.startAt)
          : b.startAt.compareTo(a.startAt),
    );
    return list;
  }

  void _retry() => setState(() {
    _items = _load();
  });

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    return SimplePage(
      title: kind.title,
      subtitle: kind.subtitle,
      children: [
        AsyncView<List<Booking>>(
          future: _items,
          onRetry: _retry,
          builder: (context, items) {
            if (items.isEmpty) {
              return EmptyState(
                icon: AppIcons.calendarDays,
                message: kind.empty,
                actionLabel: 'Explore designers',
                onAction: () => context.go(AppRoutes.search),
              );
            }
            return Column(
              children: [
                for (final b in items) ...[
                  bookingCardFor(context, b),
                  const SizedBox(height: 16),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

/// The card with the right button: upcoming → View Details; past → Book
/// Again with the same designer (Home when the designer is unknown).
Widget bookingCardFor(BuildContext context, Booking b) => BookingCard(
  booking: b,
  onViewDetails: () => context.push(AppRoutes.userBooking(b.id)),
  onBookAgain: () => b.designerId == null
      ? context.go(AppRoutes.home)
      : context.push(AppRoutes.bookAppointment(b.designerId!)),
);
