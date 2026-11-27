import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../../../core/utils/formatters.dart';
import '../../bookings/data/mock_booking_repository.dart';
import '../../bookings/domain/booking.dart';
import '../domain/user_notification.dart';

/// Notifications built from the same mock data the app shows, so every tap
/// opens something real: booking confirmations and the next appointment
/// reminder, review requests for finished visits, new posts and reels
/// from followed designers, coins and a welcome note. Read state lives in
/// memory (a new sign-in starts fresh). [simulateError] / [simulateEmpty]
/// show those states.
class MockUserNotificationRepository implements UserNotificationRepository {
  MockUserNotificationRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  final Set<String> _read = {};
  bool _allRead = false;

  Future<void> _guard([int ms = 300]) async {
    await fakeDelay(ms);
    if (simulateError) throw Exception('Mock error');
  }

  @override
  Future<List<UserNotification>> loadNotifications() async {
    await _guard();
    if (simulateEmpty) return const [];
    final now = DateTime.now();
    final items = <UserNotification>[];

    final bookings = MockBookingRepository.all;
    final upcoming = bookings.where((b) => b.status.isUpcoming).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    if (upcoming.isNotEmpty) {
      final next = upcoming.first;
      final days = DateTime(
        next.startAt.year,
        next.startAt.month,
        next.startAt.day,
      ).difference(DateTime(now.year, now.month, now.day)).inDays;
      items.add(
        UserNotification(
          id: 'n-reminder-${next.id}',
          type: UserNotificationType.appointmentReminder,
          title: 'Upcoming appointment',
          body:
              '${_what(next)} at ${next.designerName} '
              '${days <= 0
                  ? 'today'
                  : days == 1
                  ? 'tomorrow'
                  : 'in $days days'}'
              ', ${Formatters.time(next.startAt)}.',
          createdAt: now.subtract(const Duration(minutes: 40)),
          bookingId: next.id,
        ),
      );
    }
    for (final b in upcoming) {
      items.add(
        UserNotification(
          id: 'n-confirmed-${b.id}',
          type: UserNotificationType.bookingConfirmed,
          title: 'Booking confirmed',
          body:
              '${_what(b)} at ${b.designerName} on '
              '${Formatters.dateMedium(b.startAt)}.',
          createdAt: b.bookedAt ?? now.subtract(const Duration(days: 2)),
          bookingId: b.id,
        ),
      );
    }
    for (final b in bookings.where(
      (b) => b.status == BookingStatus.completed,
    )) {
      items.add(
        UserNotification(
          id: 'n-review-${b.id}',
          type: UserNotificationType.reviewRequest,
          title: 'How was your visit?',
          body: 'Rate ${b.designerName} and earn 20 coins for your review.',
          createdAt: b.endAt.add(const Duration(hours: 3)),
          bookingId: b.id,
          designerId: b.designerId,
        ),
      );
    }

    // Followed designers' newest post, and one reel.
    final followed = MockBackend.byIds(MockBackend.initialFollowing.toList());
    for (final d in followed.take(3)) {
      if (d.posts.isEmpty) continue;
      final p = d.posts.reduce((a, b) => a.hoursAgo <= b.hoursAgo ? a : b);
      items.add(
        UserNotification(
          id: 'n-post-${p.id}',
          type: UserNotificationType.newPost,
          title: '${d.name} shared a new post',
          body: p.title,
          createdAt: now.subtract(Duration(hours: p.hoursAgo)),
          designerId: d.id,
          contentId: p.id,
        ),
      );
    }
    final reelOwner = followed.where((d) => d.reels.isNotEmpty).firstOrNull;
    if (reelOwner != null) {
      final r = reelOwner.reels.first;
      items.add(
        UserNotification(
          id: 'n-reel-${r.id}',
          type: UserNotificationType.newReel,
          title: '${reelOwner.name} posted a new reel',
          body: r.title,
          createdAt: now.subtract(const Duration(days: 1, hours: 2)),
          designerId: reelOwner.id,
          contentId: r.id,
        ),
      );
    }

    items.addAll([
      UserNotification(
        id: 'n-coins-welcome',
        type: UserNotificationType.coins,
        title: 'Earn coins with every like',
        body:
            'Like a designer’s posts and reels to earn coins, then unlock '
            'their promotional coupons in Coins & Rewards.',
        createdAt: now.subtract(const Duration(days: 40)),
      ),
      UserNotification(
        id: 'n-welcome',
        type: UserNotificationType.system,
        title: 'Welcome to Flaunze',
        body: 'Discover designers near you and book your first appointment.',
        createdAt: now.subtract(const Duration(days: 40, minutes: 1)),
      ),
    ]);

    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    // Older than 3 days counts as already seen.
    return [
      for (final n in items)
        _allRead ||
                _read.contains(n.id) ||
                now.difference(n.createdAt).inDays >= 3
            ? n.markedRead()
            : n,
    ];
  }

  static String _what(Booking b) => b.serviceTitle ?? 'Your appointment';

  @override
  Future<void> markRead(String id) async {
    await _guard(150);
    _read.add(id);
  }

  @override
  Future<void> markAllRead() async {
    await _guard(200);
    _allRead = true;
  }
}
