import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/services.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/config/app_features.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/simple_page.dart';
import '../../content/presentation/widgets/content_actions.dart'
    show ContentKind;
import '../domain/insights.dart';

DesignerInsightsRepository get _repo => Services.instance.insights;

/// DESIGNER: Dashboard → View Analytics. Store visits, content views,
/// followers, bookings and direction requests for 7 / 30 / 90 days, a
/// daily visits chart and the best posts / reels.
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  AnalyticsPeriod _period = AnalyticsPeriod.month;
  late Future<StoreAnalytics> _data = _repo.loadAnalytics(_period);

  void _select(AnalyticsPeriod p) => setState(() {
    _period = p;
    _data = _repo.loadAnalytics(p);
  });

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Store Analytics',
      subtitle: 'How customers find and book your store.',
      inDesignerShell: true,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final p in AnalyticsPeriod.values)
              ChoiceChip(
                label: Text(p.label),
                selected: p == _period,
                onSelected: (_) => _select(p),
              ),
          ],
        ),
        const SizedBox(height: 16),
        AsyncView<StoreAnalytics>(
          future: _data,
          onRetry: () => _select(_period),
          errorMessage: 'Could not load your analytics.',
          builder: (context, a) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StatGrid(
                children: [
                  StatTile(
                    label: 'Store visits',
                    value: Formatters.compactCount(a.profileViews),
                    icon: AppIcons.eye,
                    note: '+${a.changePercent}% vs previous',
                  ),
                  StatTile(
                    label: 'Post & reel views',
                    value: Formatters.compactCount(a.contentViews),
                    icon: AppIcons.circlePlay,
                  ),
                  StatTile(
                    label: 'New followers',
                    value: Formatters.compactCount(a.newFollowers),
                    icon: AppIcons.users,
                  ),
                  if (AppFeatures.instance.booking)
                    StatTile(
                      label: 'Bookings',
                      value: '${a.bookings}',
                      icon: AppIcons.calendar,
                      note: '${a.conversion.toStringAsFixed(1)}% of visits',
                    ),
                ],
              ),
              const SizedBox(height: 10),
              PageCard(
                child: InfoRow(
                  icon: AppIcons.navigation,
                  title: '${a.directionRequests} direction requests',
                  detail: 'Customers who opened Google Maps to your store.',
                ),
              ),
              const PageSection('Store visits per day'),
              PageCard(child: _Bars(values: a.dailyViews)),
              const PageSection('Top posts & reels'),
              for (final c in a.topContent)
                PageCard(
                  padding: const EdgeInsets.all(10),
                  child: InkWell(
                    onTap: () => context.push(
                      AppRoutes.designerContentInsights(c.kind.word, c.id),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: AppImage(c.coverUrl, width: 48, height: 48),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body(
                                  size: 13,
                                  weight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                '${c.kind.label} · '
                                '${Formatters.compactCount(c.views)} views · '
                                '${Formatters.compactCount(c.likes)} likes',
                                style: AppText.body(
                                  size: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Simple bar chart (one bar per day).
class _Bars extends StatelessWidget {
  const _Bars({required this.values});

  final List<int> values;

  @override
  Widget build(BuildContext context) {
    final top = values.fold<int>(1, math.max);
    return Semantics(
      label:
          'Daily store visits, from ${values.first} to ${values.last}, '
          'highest $top',
      child: SizedBox(
        height: 120,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final v in values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1.5),
                  child: FractionallySizedBox(
                    heightFactor: (v / top).clamp(0.05, 1.0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// DESIGNER: post / reel "…" → View Insights.
class ContentInsightsScreen extends StatefulWidget {
  const ContentInsightsScreen({
    super.key,
    required this.kind,
    required this.contentId,
  });

  final ContentKind kind;
  final String contentId;

  @override
  State<ContentInsightsScreen> createState() => _ContentInsightsScreenState();
}

class _ContentInsightsScreenState extends State<ContentInsightsScreen> {
  late Future<ContentInsights?> _data = _load();

  Future<ContentInsights?> _load() =>
      _repo.loadContentInsights(widget.kind, widget.contentId);

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: '${widget.kind.label} Insights',
      subtitle: 'How this ${widget.kind.word} is doing.',
      inDesignerShell: true,
      children: [
        AsyncView<ContentInsights?>(
          future: _data,
          onRetry: () => setState(() => _data = _load()),
          isEmpty: (i) => i == null,
          emptyMessage: 'This ${widget.kind.word} no longer exists.',
          builder: (context, insights) {
            final i = insights!;
            final tiles = [
              ('Views', i.views, AppIcons.eye),
              ('Reach', i.reach, AppIcons.users),
              ('Likes', i.likes, AppIcons.heart),
              ('Comments', i.comments, AppIcons.messageCircle),
              ('Saves', i.saves, AppIcons.bookmark),
              ('Shares', i.shares, AppIcons.share),
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageCard(
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: AppImage(i.coverUrl, width: 64, height: 64),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          i.title,
                          style: AppText.body(
                            size: 15,
                            weight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                StatGrid(
                  columns: 3,
                  children: [
                    for (final (label, value, icon) in tiles)
                      StatTile(
                        label: label,
                        value: Formatters.compactCount(value),
                        icon: icon,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                PageCard(
                  child: InfoRow(
                    icon: AppIcons.trendingUp,
                    title: '+${i.followersGained} followers',
                    detail:
                        'People who followed you from this '
                        '${widget.kind.word}.',
                  ),
                ),
                const PageSection('Top cities'),
                PageCard(
                  child: Column(
                    children: [
                      for (final c in i.topCities)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 90,
                                child: Text(
                                  c.city,
                                  style: AppText.body(
                                    size: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: c.percent / 100,
                                    minHeight: 8,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${c.percent}%',
                                style: AppText.body(
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: AppColors.textSecondary,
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
          },
        ),
      ],
    );
  }
}
