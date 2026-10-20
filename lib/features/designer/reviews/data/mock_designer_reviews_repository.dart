import '../../../../core/mock/fake_delay.dart';
import '../../bookings/data/mock_designer_booking_repository.dart';
import '../../bookings/domain/designer_booking.dart';
import '../domain/reviews.dart';

/// One review per completed mock booking, so names and services match the
/// Bookings tab.
class MockDesignerReviewsRepository implements DesignerReviewsRepository {
  const MockDesignerReviewsRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  static const _texts = [
    'Absolutely loved the fit and the detailing. Every stitch was perfect!',
    'Very patient with my changes and delivered before the wedding.',
    'Beautiful work, though the first fitting took a little longer.',
    'The embroidery is stunning. Got so many compliments!',
  ];

  @override
  Future<ReviewSummary> loadReviews() async {
    await fakeDelay(400);
    if (simulateError) throw Exception('Mock error');
    final done = simulateEmpty
        ? const <DesignerBooking>[]
        : MockDesignerBookingRepository.fixtures
              .where((b) => b.status == DesignerBookingStatus.completed)
              .toList();
    final reviews = [
      for (final (i, b) in done.indexed)
        Review(
          id: 'rev-${b.id}',
          clientName: b.clientName,
          avatarUrl: b.clientAvatarUrl,
          rating: i % 4 == 2 ? 4 : 5,
          text: _texts[i % _texts.length],
          service: b.serviceName,
          at: b.endAt.add(const Duration(days: 2)),
        ),
    ]..sort((a, b) => b.at.compareTo(a.at));
    final byStars = {for (var s = 5; s >= 1; s--) s: 0};
    for (final r in reviews) {
      byStars[r.rating] = byStars[r.rating]! + 1;
    }
    final avg = reviews.isEmpty
        ? 0.0
        : reviews.fold<int>(0, (s, r) => s + r.rating) / reviews.length;
    return ReviewSummary(
      average: avg,
      count: reviews.length,
      byStars: byStars,
      reviews: reviews,
    );
  }
}
