import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/session/session.dart';
import '../../../../core/utils/formatters.dart';
import '../domain/designer_notification.dart';

/// Designer notifications from `GET /api/designer/notifications` (welcome,
/// sign-in, admin bulk announcements, reviews, updates, etc.).
class ApiDesignerNotificationRepository
    implements DesignerNotificationRepository {
  const ApiDesignerNotificationRepository(this._api);

  final ApiClient _api;

  static const _base = '/api/designer/notifications';

  @override
  Future<List<DesignerNotification>> loadNotifications() async {
    if (!Session.isSignedIn) return const [];
    final Object? json;
    try {
      json = await _api.get(_base);
    } on ApiException catch (e) {
      if (e.status == 404) return const [];
      rethrow;
    }
    return fromJson(json);
  }

  /// Parses the notification payload (public for tests).
  static List<DesignerNotification> fromJson(Object? json) {
    final rows = switch (json) {
      final List<dynamic> l || {'data': final List<dynamic> l} => [
        for (final r in l)
          if (r is Map<String, dynamic>) ApiMap(r),
      ],
      final Map<String, dynamic> m => ApiMap(m)
          .unwrap('data')
          .list(['notifications', 'items', 'data']),
      _ => const <ApiMap>[],
    };
    final out = <DesignerNotification>[
      for (final r in rows)
        if (_parse(r) case final n?) n,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  static DesignerNotification? _parse(ApiMap r) {
    final id = r.str(['id', '_id']);
    final title = r.str(['title', 'heading', 'subject']);
    final rawBody = r.str(['body', 'message', 'description', 'content']);
    if (id.isEmpty || (title.isEmpty && rawBody.isEmpty)) return null;
    final created =
        r.date(['createdAt', 'created_at', 'sentAt']) ?? DateTime.now();
    return DesignerNotification(
      id: id,
      type: _typeOf(r.str(['type', 'category', 'kind'])),
      title: title.isEmpty ? 'Notification' : title,
      body: Formatters.localizeIsoDatesInText(rawBody),
      createdAt: created,
      read: r.any(['read', 'isRead', 'is_read']) == true,
      bookingId: r.strOrNull(['bookingId', 'booking_id']),
    );
  }

  static NotificationType _typeOf(String raw) {
    final t = raw.trim().toLowerCase().replaceAll('_', '').replaceAll('-', '');
    return switch (t) {
      'bookingrequest' => NotificationType.bookingRequest,
      'bookingconfirmed' || 'booking' => NotificationType.bookingConfirmed,
      'review' => NotificationType.review,
      'portfolio' || 'collection' => NotificationType.portfolio,
      'feature' || 'update' => NotificationType.feature,
      'weeklysummary' || 'summary' => NotificationType.weeklySummary,
      'offer' || 'promo' || 'promotion' => NotificationType.offer,
      _ => NotificationType.system,
    };
  }

  @override
  Future<void> markRead(String id) => _patchOrPost('$_base/$id/read');

  @override
  Future<void> markAllRead() => _patchOrPost('$_base/read-all');

  Future<void> _patchOrPost(String path) async {
    try {
      await _api.patch(path);
    } on ApiException catch (e) {
      if (e.status == 404 || e.status == 405) {
        await _api.post(path);
        return;
      }
      rethrow;
    }
  }
}
