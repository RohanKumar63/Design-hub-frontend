/// What a customer notification is about; decides its icon, colour and
/// where a tap goes.
enum UserNotificationType {
  appointmentReminder,
  bookingConfirmed,
  reviewRequest,
  newPost,
  newReel,
  coins,
  offer,
  system,
}

/// Filter chips on the Notifications page. Order = display order.
enum UserNotificationFilter {
  all('All'),
  bookings('Bookings'),
  designers('Designers'),
  rewards('Rewards');

  const UserNotificationFilter(this.label);

  final String label;

  /// The chips to show; [bookings] only while booking is switched on.
  static List<UserNotificationFilter> shown({required bool booking}) => [
    for (final f in values)
      if (booking || f != bookings) f,
  ];

  bool matches(UserNotificationType t) => switch (this) {
    all => true,
    bookings =>
      t == UserNotificationType.appointmentReminder ||
          t == UserNotificationType.bookingConfirmed ||
          t == UserNotificationType.reviewRequest,
    designers =>
      t == UserNotificationType.newPost || t == UserNotificationType.newReel,
    rewards =>
      t == UserNotificationType.coins || t == UserNotificationType.offer,
  };
}

/// One row on the customer Notifications page.
class UserNotification {
  const UserNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.read = false,
    this.bookingId,
    this.designerId,
    this.contentId,
  });

  final String id;
  final UserNotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;

  /// Booking notifications: opens that booking.
  final String? bookingId;

  /// Designer notifications (new post / reel, review request): that store.
  final String? designerId;

  /// The post or reel it is about (opens it in place).
  final String? contentId;

  UserNotification markedRead() => UserNotification(
    id: id,
    type: type,
    title: title,
    body: body,
    createdAt: createdAt,
    read: true,
    bookingId: bookingId,
    designerId: designerId,
    contentId: contentId,
  );
}

/// The signed-in customer's notifications. Mock now, backend later.
abstract interface class UserNotificationRepository {
  /// Newest first.
  Future<List<UserNotification>> loadNotifications();
  Future<void> markRead(String id);
  Future<void> markAllRead();
}
