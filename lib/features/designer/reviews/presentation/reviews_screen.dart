import 'package:flutter/material.dart';

import '../../../../app/di/services.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/simple_page.dart';
import '../domain/reviews.dart';

/// DESIGNER: Notifications → a review. Average rating, star breakdown and
/// every review.
class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key});

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  DesignerReviewsRepository get _repo => Services.instance.reviews;
  late Future<ReviewSummary> _data = _repo.loadReviews();

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Reviews',
      subtitle: 'What clients say after their appointment.',
      inDesignerShell: true,
      children: [
        AsyncView<ReviewSummary>(
          future: _data,
          onRetry: () => setState(() => _data = _repo.loadReviews()),
          isEmpty: (s) => s.count == 0,
          emptyMessage:
              'No reviews yet. Clients can review you after a '
              'completed booking.',
          emptyIcon: AppIcons.star,
          builder: (context, s) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageCard(
                child: Row(
                  children: [
                    Column(
                      children: [
                        Text(
                          s.average.toStringAsFixed(1),
                          style: AppText.heading(
                            size: 36,
                            weight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        _Stars(rating: s.average.round()),
                        const SizedBox(height: 4),
                        Text(
                          Formatters.reviews(s.count),
                          style: AppText.body(
                            size: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        children: [
                          for (final star in [5, 4, 3, 2, 1])
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: [
                                  Text(
                                    '$star',
                                    style: AppText.body(
                                      size: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: (s.byStars[star] ?? 0) / s.count,
                                        minHeight: 6,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              for (final r in s.reviews)
                PageCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _Avatar(url: r.avatarUrl, name: r.clientName),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.clientName,
                                  style: AppText.body(
                                    size: 14,
                                    weight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${r.service} · '
                                  '${Formatters.dateMedium(r.at)}',
                                  style: AppText.body(
                                    size: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _Stars(rating: r.rating),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        r.text,
                        style: AppText.body(
                          size: 13,
                          color: AppColors.textBody,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.rating});

  final int rating;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$rating out of 5 stars',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            AppIcon(
              i <= rating ? AppIcons.starFilled : AppIcons.star,
              size: 14,
              color: AppColors.secondary,
            ),
        ],
      ),
    );
  }
}

/// Client photo, or their initial when there is none.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.url, required this.name});

  final String? url;
  final String name;

  @override
  Widget build(BuildContext context) {
    if (url != null && url!.isNotEmpty) {
      return ClipOval(child: AppImage(url, width: 36, height: 36));
    }
    return CircleAvatar(
      radius: 18,
      backgroundColor: AppColors.primaryLight,
      child: Text(
        name.characters.first.toUpperCase(),
        style: AppText.body(
          size: 14,
          weight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
