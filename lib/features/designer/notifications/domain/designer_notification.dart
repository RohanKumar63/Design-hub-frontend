/// What a notification is about; decides its icon, colour and where a tap
/// goes.
enum NotificationType {
  bookingRequest,
  bookingConfirmed,
  message,
  review,
  payment,
  portfolio,
  feature,
  weeklySummary,
  system,
  offer,
}

/// Filter chips on the Notifications page. Order = display order.
enum NotificationFilter {
  all('All'),
  bookings('Bookings'),
  messages('Messages'),
  reviews('Reviews'),
  payments('Payments'),
  updates('Updates');

  const NotificationFilter(this.label);

  final String label;

  bool matches(NotificationType t) => switch (this) {
    all => true,
    bookings =>
      t == NotificationType.bookingRequest ||
          t == NotificationType.bookingConfirmed ||
          t == NotificationType.weeklySummary,
    messages => t == NotificationType.message,
    reviews => t == NotificationType.review,
    payments => t == NotificationType.payment,
    updates =>
      t == NotificationType.portfolio ||
          t == NotificationType.feature ||
          t == NotificationType.system ||
          t == NotificationType.offer,
  };
}

/// One row on the Notifications page (Figma 128:6).
class DesignerNotification {
  const DesignerNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.read = false,
    this.bookingId,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;

  /// Booking notifications: opens that booking.
  final String? bookingId;

  DesignerNotification markedRead() => DesignerNotification(
    id: id,
    type: type,
    title: title,
    body: body,
    createdAt: createdAt,
    read: true,
    bookingId: bookingId,
  );
}

/// The signed-in designer's notifications. Mock now, backend later.
abstract interface class DesignerNotificationRepository {
  /// Newest first.
  Future<List<DesignerNotification>> loadNotifications();
  Future<void> markRead(String id);
  Future<void> markAllRead();
}
