import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/mock/mock_session.dart';
import '../../../../../core/widgets/notification_bell.dart';

import '../../../../../core/widgets/confirm_dialog.dart';
import '../../data/mock_booking_repository.dart';
import '../../domain/booking.dart';
import '../../domain/booking_repository.dart';
import '../widgets/booking_card.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/content/app_banners.dart';

enum _Filter {
  all('All'),
  upcoming('Upcoming'),
  completed('Completed'),
  cancelled('Cancelled');

  const _Filter(this.label);

  final String label;
}

/// "My Bookings" tab (Figma 55:625).
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({
    super.key,
    this.repository = const MockBookingRepository(),
  });

  final BookingRepository repository;

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  _Filter _filter = _Filter.all;
  List<Booking> _bookings = const [];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final items = await widget.repository.loadBookings();
      if (!mounted) return;
      setState(() {
        _bookings = items;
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

  void _comingSoon(String what) {
    // TODO(confirm): wire to the real flow once its screen exists.
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$what is coming soon')));
  }

  Future<void> _cancel(Booking booking) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Cancel booking?',
      message:
          'Your appointment with ${booking.designerName} will be cancelled.',
      confirmLabel: 'Cancel booking',
      cancelLabel: 'Keep it',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() {
      _bookings = [
        for (final b in _bookings)
          if (b.id == booking.id)
            b.copyWith(status: BookingStatus.cancelled)
          else
            b,
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final upcoming = _bookings.where((b) => b.status.isUpcoming).toList();
    final completed = _bookings
        .where((b) => b.status == BookingStatus.completed)
        .toList();
    final cancelled = _bookings
        .where((b) => b.status == BookingStatus.cancelled)
        .toList();

    return ColoredBox(
      color: AppColors.pageBg,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: bottomInset + 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Header(),
              _FilterTabs(
                selected: _filter,
                onChanged: (f) => setState(() => _filter = f),
              ),
              _PromoBanner(onExplore: () => context.go(AppRoutes.home)),
              if (_loading)
                const _Loading()
              else if (_failed)
                _Message(
                  text: 'Something went wrong.',
                  actionLabel: 'Retry',
                  onAction: _load,
                )
              else ...[
                if (_filter == _Filter.all || _filter == _Filter.upcoming)
                  _Section(
                    title: 'Upcoming Bookings',
                    items: upcoming,
                    emptyText: 'No upcoming bookings',
                    itemBuilder: (b) => BookingCard(
                      booking: b,
                      onSecondary: () => b.canReschedule
                          ? _comingSoon('Rescheduling')
                          : _cancel(b),
                      onViewDetails: () => _comingSoon('Booking details'),
                    ),
                  ),
                if (_filter == _Filter.all || _filter == _Filter.completed)
                  _Section(
                    title: 'Past Bookings',
                    items: completed,
                    emptyText: 'No past bookings',
                    itemBuilder: (b) => BookingCard(
                      booking: b,
                      onBookAgain: () => context.go(AppRoutes.home),
                    ),
                  ),
                if (_filter == _Filter.cancelled)
                  _Section(
                    title: 'Cancelled Bookings',
                    items: cancelled,
                    emptyText: 'No cancelled bookings',
                    itemBuilder: (b) => BookingCard(
                      booking: b,
                      onBookAgain: () => context.go(AppRoutes.home),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Bookings',
                  style: AppText.heading(
                    size: 32,
                    weight: FontWeight.w700,
                    color: AppColors.pine,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage your appointments and stay updated.',
                  style: AppText.body(size: 14, color: AppColors.slate),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // TODO(confirm): open Notifications (PRD 6.11).
          NotificationBell(
            unreadCount: MockSession.unreadNotifications,
            size: 44,
            iconSize: 22,
            borderColor: AppColors.borderCool,
            iconColor: AppColors.pine,
          ),
        ],
      ),
    );
  }
}

class _FilterTabs extends StatelessWidget {
  const _FilterTabs({required this.selected, required this.onChanged});

  final _Filter selected;
  final ValueChanged<_Filter> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        itemCount: _Filter.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final filter = _Filter.values[i];
          final active = filter == selected;
          return Semantics(
            button: true,
            selected: active,
            label: filter.label,
            child: GestureDetector(
              onTap: () => onChanged(filter),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: active ? 20 : 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: active ? AppColors.pine : AppColors.chipInactive,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  filter.label,
                  style: AppText.body(
                    size: 13,
                    weight: active ? FontWeight.w600 : FontWeight.w500,
                    color: active ? Colors.white : AppColors.slate,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.onExplore});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    // Grows past 185 if text scaling / long copy needs it, instead of overflowing.
    return Container(
      constraints: const BoxConstraints(minHeight: 185),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.promoBg,
        borderRadius: BorderRadius.circular(24),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Book your next appointment',
                      style: AppText.heading(
                        size: 20,
                        weight: FontWeight.w700,
                        color: AppColors.pine,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Discover top designers and get personalized styling.',
                      style: AppText.body(size: 11, color: AppColors.slate),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: onExplore,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.pine,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'Explore Designers',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body(
                                  size: 11,
                                  weight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const AppIcon(
                              AppIcons.arrowRight,
                              size: 10,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 163,
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(180),
                  bottomLeft: Radius.circular(100),
                ),
                child: const BannerImage(BannerSlot.bookingsPromo),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.items,
    required this.emptyText,
    required this.itemBuilder,
  });

  final String title;
  final List<Booking> items;
  final String emptyText;
  final Widget Function(Booking) itemBuilder;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  Formatters.titleWithCount(title, items.length),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.heading(
                    size: 20,
                    weight: FontWeight.w700,
                    color: AppColors.pine,
                  ),
                ),
              ),
              if (items.isNotEmpty) const SizedBox(width: 8),
              if (items.isNotEmpty)
                Row(
                  children: [
                    Text(
                      'See all',
                      style: AppText.body(
                        size: 13,
                        weight: FontWeight.w600,
                        color: AppColors.goldSoft,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const AppIcon(
                      AppIcons.chevronRight,
                      size: 12,
                      color: AppColors.goldSoft,
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  emptyText,
                  style: AppText.body(size: 14, color: AppColors.slate),
                ),
              ),
            )
          else
            for (final booking in items) ...[
              itemBuilder(booking),
              const SizedBox(height: 16),
            ],
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
      child: Column(
        children: [
          for (var i = 0; i < 2; i++) ...[
            Container(
              height: 170,
              decoration: BoxDecoration(
                color: const Color(0xFFE9E2D8),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          children: [
            Text(text, style: AppText.body(size: 14, color: AppColors.slate)),
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel,
                style: AppText.body(
                  size: 14,
                  weight: FontWeight.w600,
                  color: AppColors.pine,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
