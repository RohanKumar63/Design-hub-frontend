/// A client's review of a completed booking.
class Review {
  const Review({
    required this.id,
    required this.clientName,
    required this.rating,
    required this.text,
    required this.service,
    required this.at,
    this.avatarUrl,
  });

  final String id;
  final String clientName;

  /// 1–5.
  final int rating;
  final String text;
  final String service;
  final DateTime at;
  final String? avatarUrl;
}

class ReviewSummary {
  const ReviewSummary({
    required this.average,
    required this.count,
    required this.byStars,
    required this.reviews,
  });

  final double average;
  final int count;

  /// Stars (5 … 1) → number of reviews.
  final Map<int, int> byStars;

  /// Newest first.
  final List<Review> reviews;
}

/// Reviews of the signed-in designer (`GET /designer/reviews`).
abstract interface class DesignerReviewsRepository {
  Future<ReviewSummary> loadReviews();
}
