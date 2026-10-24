import 'package:flutter/material.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../domain/coins.dart';

/// Profile → Coins: balance, how to earn more, and the history.
class CoinsScreen extends StatefulWidget {
  const CoinsScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services].
  final RewardsRepository? repository;

  @override
  State<CoinsScreen> createState() => _CoinsScreenState();
}

class _CoinsScreenState extends State<CoinsScreen> {
  RewardsRepository get _repo => widget.repository ?? Services.instance.rewards;

  late Future<CoinSummary> _coins = _repo.loadCoins();

  void _retry() => setState(() {
    _coins = _repo.loadCoins();
  });

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Coins',
      subtitle: 'Earn coins as you discover and book designers.',
      children: [
        AsyncView<CoinSummary>(
          future: _coins,
          onRetry: _retry,
          errorMessage: 'Could not load your coins.',
          builder: (context, c) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _BalanceCard(
                balance: c.balance,
                thisMonth: c.earnedThisMonth(DateTime.now()),
              ),
              const PageSection('How to earn'),
              for (final w in c.ways) _WayRow(way: w),
              const PageSection('History'),
              if (c.history.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No coins yet. Complete a booking to earn your first.',
                    style: AppText.body(
                      size: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              else
                PageCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      for (final (i, e) in c.history.indexed) ...[
                        if (i > 0)
                          const Divider(height: 1, color: AppColors.divider),
                        _HistoryRow(entry: e),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                'Coins are added once the activity is confirmed. Ways to '
                'use them are coming soon.',
                style: AppText.body(
                  size: 11,
                  color: AppColors.textHint,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Icon for an activity (the backend only sends the kind).
String _iconFor(CoinActivity a) => switch (a) {
  CoinActivity.signup => AppIcons.gift,
  CoinActivity.booking => AppIcons.calendarCheck,
  CoinActivity.review => AppIcons.star,
  CoinActivity.referral => AppIcons.userPlus,
  CoinActivity.profile => AppIcons.user,
  CoinActivity.other => AppIcons.coins,
};

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.thisMonth});

  final int balance;
  final int thisMonth;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label:
          'Coin balance: $balance coins'
          '${thisMonth > 0 ? ', $thisMonth earned this month' : ''}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.secondaryLight, AppColors.surfaceVariant],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: const AppIcon(
                AppIcons.coins,
                size: 28,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your balance',
                    style: AppText.body(
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      text: Formatters.compactCount(balance),
                      style: AppText.heading(
                        size: 36,
                        weight: FontWeight.w700,
                        color: AppColors.primaryDark,
                        height: 1.15,
                      ),
                      children: [
                        TextSpan(
                          text: '  coins',
                          style: AppText.body(
                            size: 14,
                            weight: FontWeight.w600,
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (thisMonth > 0)
                    Text(
                      '+$thisMonth earned this month',
                      style: AppText.body(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AppColors.success,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WayRow extends StatelessWidget {
  const _WayRow({required this.way});

  final CoinWay way;

  @override
  Widget build(BuildContext context) {
    final w = way;
    return PageCard(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: AppIcon(
              _iconFor(w.activity),
              size: 20,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  w.title,
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  w.detail,
                  style: AppText.body(
                    size: 12,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _CoinChip(text: w.done ? 'Done' : '+${w.coins}', muted: w.done),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry});

  final CoinEntry entry;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final earned = e.coins >= 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          AppIcon(_iconFor(e.activity), size: 18, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  Formatters.dateMedium(e.date),
                  style: AppText.body(size: 11, color: AppColors.textHint),
                ),
              ],
            ),
          ),
          Text(
            '${earned ? '+' : '−'}${e.coins.abs()}',
            style: AppText.body(
              size: 14,
              weight: FontWeight.w700,
              color: earned ? AppColors.success : AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}

class _CoinChip extends StatelessWidget {
  const _CoinChip({required this.text, this.muted = false});

  final String text;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: muted ? AppColors.surfaceVariant : AppColors.secondaryLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!muted) ...[
            const AppIcon(AppIcons.coins, size: 12, color: AppColors.secondary),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: AppText.body(
              size: 12,
              weight: FontWeight.w700,
              color: muted ? AppColors.textSecondary : AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }
}
