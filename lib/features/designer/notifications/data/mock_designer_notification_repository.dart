import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../../../core/utils/formatters.dart';
import '../../bookings/data/mock_designer_booking_repository.dart';
import '../domain/designer_notification.dart';

/// Notifications built from the same mock data the other designer pages
/// show (real booking ids, client names, services, portfolio titles), so a
/// tap lands on a page that matches. Times are relative to now. Read state
/// lasts until the app restarts ([reset] for tests).
class MockDesignerNotificationRepository
    implements DesignerNotificationRepository {
  const MockDesignerNotificationRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  /// Older ones start as read.
  static const _initialRead = {
    'n4', 'n5', 'n6', 'n7', 'n8', 'n9', 'n10', 'n11', 'n12', //
  };
  static final Set<String> _read = {..._initialRead};

  /// Puts the starting read state back (tests).
  static void reset() => _read
    ..clear()
    ..addAll(_initialRead);

  Future<void> _guard([int ms = 400]) async {
    await fakeDelay(ms);
    if (simulateError) throw Exception('Mock error');
  }

  static List<DesignerNotification> _build() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime daysAgo(int d, int h, int m) =>
        today.subtract(Duration(days: d)).add(Duration(hours: h, minutes: m));
    final bookings = {
      for (final b in MockDesignerBookingRepository.fixtures) b.id: b,
    };
    final request = bookings['db1']!;
    final confirmed = bookings['db2']!;
    String when(DateTime t) =>
        '${Formatters.dateMedium(t)} at ${Formatters.time(t)}';
    final store = MockBackend.designer(MockBackend.currentDesignerId)!;
    final portfolioTitle = store.collections.isEmpty
        ? 'Bridal Lehenga'
        : store.collections.first.title;
    return [
      DesignerNotification(
        id: 'n1',
        type: NotificationType.bookingRequest,
        title: 'New Booking Request',
        body:
            '${request.clientName} has requested a ${request.serviceName} '
            'on ${when(request.startAt)}.',
        createdAt: now.subtract(const Duration(minutes: 2)),
        bookingId: request.id,
      ),
      DesignerNotification(
        id: 'n2',
        type: NotificationType.message,
        title: 'New Message',
        body:
            '${bookings['db3']!.clientName}: Hi! I loved your work. Can we '
            'discuss a custom design?',
        createdAt: now.subtract(const Duration(minutes: 15)),
      ),
      DesignerNotification(
        id: 'n3',
        type: NotificationType.review,
        title: 'New Review',
        body: 'Ritika Kumar gave you a 5★ rating.',
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
      DesignerNotification(
        id: 'n4',
        type: NotificationType.payment,
        title: 'Payment Received',
        body:
            'You have received a payment of ${Formatters.rupees(5000)} for '
            '${confirmed.serviceName}.',
        createdAt: daysAgo(1, 18, 30),
      ),
      DesignerNotification(
        id: 'n5',
        type: NotificationType.portfolio,
        title: 'Portfolio Approved',
        body:
            "Your portfolio item '$portfolioTitle' has been approved and is "
            'now live.',
        createdAt: daysAgo(1, 15, 15),
      ),
      DesignerNotification(
        id: 'n6',
        type: NotificationType.feature,
        title: 'New Feature',
        body:
            "Check out our new 'Client Notes' feature to better manage your "
            'orders.',
        createdAt: daysAgo(1, 11, 20),
      ),
      DesignerNotification(
        id: 'n7',
        type: NotificationType.bookingConfirmed,
        title: 'Booking Confirmed',
        body:
            '${confirmed.clientName} has confirmed the booking for '
            '${confirmed.serviceName} on ${when(confirmed.startAt)}.',
        createdAt: daysAgo(2, 10, 0),
        bookingId: confirmed.id,
      ),
      DesignerNotification(
        id: 'n8',
        type: NotificationType.message,
        title: 'New Message',
        body:
            '${bookings['db4']!.clientName}: Do you have this design in a '
            'different color?',
        createdAt: daysAgo(3, 16, 0),
      ),
      DesignerNotification(
        id: 'n9',
        type: NotificationType.weeklySummary,
        title: 'Weekly Summary',
        body:
            'You received ${MockDesignerBookingRepository.fixtures.length} '
            'bookings this week. Keep up the great work!',
        createdAt: daysAgo(4, 9, 0),
      ),
      DesignerNotification(
        id: 'n10',
        type: NotificationType.system,
        title: 'System Update',
        body:
            "We've updated our Terms of Service. Please take a moment to "
            'review them.',
        createdAt: daysAgo(5, 12, 0),
      ),
      DesignerNotification(
        id: 'n11',
        type: NotificationType.offer,
        title: 'Special Offer',
        body: 'Get 20% off on premium tools for designers. Limited time only!',
        createdAt: daysAgo(6, 10, 0),
      ),
      DesignerNotification(
        id: 'n12',
        type: NotificationType.review,
        title: 'New Review',
        body: '${bookings['db5']!.clientName} gave you a 4★ rating.',
        createdAt: daysAgo(12, 14, 0),
      ),
    ];
  }

  @override
  Future<List<DesignerNotification>> loadNotifications() async {
    await _guard();
    if (simulateEmpty) return const [];
    return [
      for (final n in _build()) _read.contains(n.id) ? n.markedRead() : n,
    ];
  }

  @override
  Future<void> markRead(String id) async {
    await _guard(150);
    _read.add(id);
  }

  @override
  Future<void> markAllRead() async {
    await _guard(250);
    _read.addAll([for (final n in _build()) n.id]);
  }
}
