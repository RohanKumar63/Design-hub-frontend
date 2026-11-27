import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_decor.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../../../../core/widgets/state_views.dart';
import '../../domain/wallet.dart';
import '../coin_widgets.dart';
import '../coupon_pass.dart';

WalletRepository get _wallet => Services.instance.wallet;

void _toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

// ── My Wallet ───────────────────────────────────────────────────────────────

/// Profile → Coins: total coins, coins by designer and recent activity.
class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  // `ignore`: pages show load errors themselves; without it a failed load
  // also surfaces as an unhandled error before the FutureBuilder listens.
  late Future<WalletSummary> _data = _wallet.loadWallet()..ignore();
  int _tab = 0;

  void _reload() => setState(() {
    _data = _wallet.loadWallet()..ignore();
  });

  Future<void> _open(String route) async {
    await context.push(route);
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Coins & Rewards',
      subtitle: 'Coins you earn by liking designers’ posts and reels.',
      trailing: IconButton(
        tooltip: 'My coupons',
        onPressed: () => _open(AppRoutes.userMyCoupons),
        icon: const AppIcon(
          AppIcons.ticket,
          size: 22,
          color: AppColors.primary,
        ),
      ),
      children: [
        AsyncView<WalletSummary>(
          future: _data,
          onRetry: _reload,
          errorMessage: 'Could not load your rewards.',
          builder: (context, w) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TotalCard(
                total: w.totalCoins,
                activeCoupons: w.activeCoupons,
                onCoupons: () => _open(AppRoutes.userMyCoupons),
              ),
              const SizedBox(height: 12),
              const _HowItWorks(
                text:
                    'Like a designer’s post or reel to earn 1 promotional coin '
                    'from them. Redeem coins for store discount coupons (no '
                    'cash value) and show the code at their store.',
              ),
              const SizedBox(height: 8),
              UnderlineTabs(
                labels: const ['By Designer', 'Recent Activity'],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
              const SizedBox(height: 12),
              if (_tab == 0)
                if (w.byDesigner.isEmpty)
                  const EmptyState(
                    icon: AppIcons.heart,
                    message:
                        'No coins yet.\nLike a reel or post to start earning.',
                  )
                else
                  for (final d in w.byDesigner)
                    _DesignerRow(
                      coins: d,
                      onTap: () =>
                          _open(AppRoutes.userWalletDesigner(d.designerId)),
                    )
              else
                _ActivityList(items: w.activity, showDesigner: true),
            ],
          ),
        ),
      ],
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({
    required this.total,
    required this.activeCoupons,
    required this.onCoupons,
  });

  final int total;
  final int activeCoupons;
  final VoidCallback onCoupons;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          'Total coins $total. $activeCoupons active coupons. Open my coupons',
      excludeSemantics: true,
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onCoupons,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Coins',
                        style: AppText.body(
                          size: 13,
                          color: AppColors.onScrimMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const CoinBadge(size: 36),
                          const SizedBox(width: 10),
                          Text(
                            '$total',
                            style: AppText.heading(
                              size: 34,
                              weight: FontWeight.w700,
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        activeCoupons == 0
                            ? 'No active coupons'
                            : '$activeCoupons active '
                                  '${activeCoupons == 1 ? 'coupon' : 'coupons'}',
                        style: AppText.body(
                          size: 12,
                          weight: FontWeight.w600,
                          color: AppColors.secondaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
                const AppIcon(
                  AppIcons.chevronRight,
                  size: 22,
                  color: AppColors.onPrimary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppIcon(AppIcons.info, size: 16, color: AppColors.secondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppText.body(
                size: 12,
                color: AppColors.textBody,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DesignerRow extends StatelessWidget {
  const _DesignerRow({required this.coins, required this.onTap});

  final DesignerCoins coins;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = coins;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        label: '${d.designerName}, ${d.coins} coins',
        excludeSemantics: true,
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ClipOval(child: AppImage(d.logoUrl, width: 44, height: 44)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      d.designerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 14,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  CoinAmount(
                    coins: d.coins,
                    style: AppText.body(
                      size: 14,
                      weight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const AppIcon(
                    AppIcons.chevronRight,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityList extends StatelessWidget {
  const _ActivityList({required this.items, required this.showDesigner});

  final List<CoinActivity> items;
  final bool showDesigner;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const EmptyState(
        icon: AppIcons.history,
        message: 'No coin activity yet.',
      );
    }
    return PageCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: [
          for (final (i, a) in items.indexed) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.divider),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  AppIcon(
                    switch (a.move) {
                      CoinMove.likeReel => AppIcons.circlePlay,
                      CoinMove.likePost => AppIcons.heart,
                      CoinMove.unlockCoupon => AppIcons.ticket,
                    },
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          showDesigner
                              ? '${a.title} · ${a.designerName}'
                              : a.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 13,
                            weight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          Formatters.notificationTime(a.date),
                          style: AppText.body(
                            size: 11,
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${a.coins >= 0 ? '+' : '−'}${a.coins.abs()}',
                    style: AppText.body(
                      size: 14,
                      weight: FontWeight.w700,
                      color: a.coins >= 0 ? AppColors.success : AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── One designer's wallet ───────────────────────────────────────────────────

/// Coins from one designer, their coupons to unlock and the activity.
class DesignerWalletScreen extends StatefulWidget {
  const DesignerWalletScreen({super.key, required this.designerId});

  final String designerId;

  @override
  State<DesignerWalletScreen> createState() => _DesignerWalletScreenState();
}

class _DesignerWalletScreenState extends State<DesignerWalletScreen> {
  late Future<DesignerWallet> _data = _load()..ignore();
  int _tab = 0;

  Future<DesignerWallet> _load() =>
      _wallet.loadDesignerWallet(widget.designerId);

  void _reload() => setState(() {
    _data = _load()..ignore();
  });

  Future<void> _openCoupon(Coupon c) async {
    await context.push(AppRoutes.userCoupon(c.id));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Coins & Coupons',
      children: [
        AsyncView<DesignerWallet>(
          future: _data,
          onRetry: _reload,
          errorMessage: 'Could not load these rewards.',
          builder: (context, w) {
            final d = w.coins;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DesignerBanner(coins: d),
                const SizedBox(height: 12),
                PageCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your coins from ${d.designerName}',
                        style: AppText.body(
                          size: 13,
                          weight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      CoinAmount(
                        coins: d.coins,
                        size: 26,
                        style: AppText.heading(
                          size: 30,
                          weight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
                _HowItWorks(
                  text:
                      'Earn 1 coin for every like on ${d.designerName}’s posts '
                      'and reels.',
                ),
                const SizedBox(height: 8),
                UnderlineTabs(
                  labels: const ['Available Coupons', 'Activity'],
                  index: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
                const SizedBox(height: 12),
                if (_tab == 0)
                  if (w.coupons.isEmpty)
                    const EmptyState(
                      icon: AppIcons.ticket,
                      message: 'You have unlocked every coupon here.',
                    )
                  else
                    for (final c in w.coupons)
                      _CouponOffer(
                        coupon: c,
                        haveCoins: d.coins,
                        onOpen: () => _openCoupon(c),
                      )
                else
                  _ActivityList(items: w.activity, showDesigner: false),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: () =>
                        context.go(AppRoutes.designerProfile(d.designerId)),
                    child: Text(
                      'Visit ${d.designerName}',
                      style: AppText.body(
                        size: 13,
                        weight: FontWeight.w600,
                        color: AppColors.secondary,
                      ),
                    ),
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

class _DesignerBanner extends StatelessWidget {
  const _DesignerBanner({required this.coins});

  final DesignerCoins coins;

  @override
  Widget build(BuildContext context) {
    final d = coins;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 140,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppImage(d.coverUrl, fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.scrimStrong, Colors.transparent],
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: AppImage(d.logoUrl, width: 52, height: 52),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          d.designerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.heading(
                            size: 20,
                            weight: FontWeight.w700,
                            color: AppColors.onPrimary,
                          ),
                        ),
                        if (d.category.isNotEmpty)
                          Text(
                            d.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(
                              size: 11,
                              color: AppColors.onScrimMuted,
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
    );
  }
}

/// Coupon to unlock: discount on the left, cost + Unlock on the right.
class _CouponOffer extends StatelessWidget {
  const _CouponOffer({
    required this.coupon,
    required this.haveCoins,
    required this.onOpen,
  });

  final Coupon coupon;
  final int haveCoins;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = coupon;
    final (bg, fg) = couponTierColors(c.discountPercent);
    final enough = haveCoins >= c.costCoins;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        label:
            '${c.title}, minimum order ${Formatters.rupees(c.minOrder)}, '
            '${c.costCoins} coins',
        excludeSemantics: true,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.title,
                          style: AppText.heading(
                            size: 22,
                            weight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                        Text(
                          'Min. order ${Formatters.rupees(c.minOrder)}',
                          style: AppText.body(size: 12, color: fg),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      CoinAmount(
                        coins: c.costCoins,
                        style: AppText.body(
                          size: 13,
                          weight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: enough
                              ? AppColors.primary
                              : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          enough ? 'Unlock' : 'Need ${c.costCoins - haveCoins}',
                          style: AppText.body(
                            size: 12,
                            weight: FontWeight.w600,
                            color: enough
                                ? AppColors.onPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Coupon details / unlock ─────────────────────────────────────────────────

/// One coupon: what it gives, its rules and (if locked) Unlock Coupon. Once
/// unlocked it shows the code to show at the store.
class CouponDetailsScreen extends StatefulWidget {
  const CouponDetailsScreen({super.key, required this.couponId});

  final String couponId;

  @override
  State<CouponDetailsScreen> createState() => _CouponDetailsScreenState();
}

class _CouponDetailsScreenState extends State<CouponDetailsScreen> {
  late Future<(Coupon, int)> _data = _load()..ignore();
  bool _busy = false;

  Future<(Coupon, int)> _load() async {
    final coupon = await _wallet.loadCoupon(widget.couponId);
    final wallet = await _wallet.loadDesignerWallet(coupon.designerId);
    return (coupon, wallet.coins.coins);
  }

  void _reload() => setState(() {
    _data = _load()..ignore();
  });

  Future<void> _unlock(Coupon c) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final unlocked = await _wallet.unlockCoupon(c.id);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      _toast(
        context,
        'Coupon unlocked! Show the QR at ${unlocked.designerName}.',
      );
      _reload();
    } on CouponException catch (e) {
      if (mounted) _toast(context, e.message);
    } catch (_) {
      if (mounted) _toast(context, 'Could not unlock. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(Coupon, int)>(
      future: _data,
      builder: (context, snap) {
        final data = snap.data;
        final c = data?.$1;
        final have = data?.$2 ?? 0;
        return SimplePage(
          title: 'Coupon Details',
          bottom: c == null || c.state != CouponState.available
              ? null
              : Row(
                  children: [
                    Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.secondaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: CoinAmount(
                        coins: c.costCoins,
                        size: 18,
                        style: AppText.body(
                          size: 15,
                          weight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PageButton(
                        label: have >= c.costCoins
                            ? 'Unlock Coupon'
                            : 'Need ${c.costCoins - have} more coins',
                        busy: _busy,
                        onPressed: have >= c.costCoins
                            ? () => _unlock(c)
                            : null,
                      ),
                    ),
                  ],
                ),
          children: [
            if (snap.connectionState != ConnectionState.done)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (c == null)
              ErrorState(
                message: snap.error is CouponException
                    ? '${snap.error}'
                    : 'Could not load this coupon.',
                onRetry: _reload,
              )
            else
              _CouponBody(coupon: c, haveCoins: have),
          ],
        );
      },
    );
  }
}

class _CouponBody extends StatelessWidget {
  const _CouponBody({required this.coupon, required this.haveCoins});

  final Coupon coupon;
  final int haveCoins;

  @override
  Widget build(BuildContext context) {
    final c = coupon;
    if (c.redemptionId != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 4),
          CouponPass(coupon: c),
          if (c.state == CouponState.active) ...[
            const PageSection('How to Redeem'),
            const RedeemSteps(),
          ],
        ],
      );
    }
    final (bg, fg) = couponTierColors(c.discountPercent);
    final rows = [
      (AppIcons.badgePercent, 'Discount', c.title),
      (AppIcons.shoppingCart, 'Minimum Order', Formatters.rupees(c.minOrder)),
      (AppIcons.calendar, 'Validity', Formatters.dateMedium(c.validUntil)),
      (AppIcons.info, 'Applicable On', c.applicableOn),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              AppImage(c.imageUrl, width: 96, height: 96, fit: BoxFit.cover),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.title,
                      style: AppText.heading(
                        size: 24,
                        weight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                    Text(
                      'Min. order ${Formatters.rupees(c.minOrder)}',
                      style: AppText.body(size: 12, color: fg),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ClipOval(child: AppImage(c.logoUrl, width: 40, height: 40)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.designerName,
                    style: AppText.body(
                      size: 14,
                      weight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (c.category.isNotEmpty)
                    Text(
                      c.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const PageSection('Coupon Details'),
        PageCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              for (final (i, (icon, label, value)) in rows.indexed) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.divider),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppIcon(icon, size: 18, color: AppColors.textSecondary),
                      const SizedBox(width: 10),
                      Text(
                        label,
                        style: AppText.body(
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          value,
                          textAlign: TextAlign.right,
                          style: AppText.body(
                            size: 13,
                            weight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (c.state == CouponState.available)
          Text(
            'You have $haveCoins coins from ${c.designerName}.',
            style: AppText.body(size: 12, color: AppColors.textSecondary),
          ),
      ],
    );
  }
}

// ── My Coupons ──────────────────────────────────────────────────────────────

/// Unlocked coupons: Active (code to show at the store) and Used.
class MyCouponsScreen extends StatefulWidget {
  const MyCouponsScreen({super.key});

  @override
  State<MyCouponsScreen> createState() => _MyCouponsScreenState();
}

class _MyCouponsScreenState extends State<MyCouponsScreen> {
  late Future<List<Coupon>> _data = _wallet.loadMyCoupons()..ignore();
  int _tab = 0;

  void _reload() => setState(() {
    _data = _wallet.loadMyCoupons()..ignore();
  });

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'My Coupons',
      subtitle: 'Open a coupon and show its QR at the store.',
      children: [
        AsyncView<List<Coupon>>(
          future: _data,
          onRetry: _reload,
          errorMessage: 'Could not load your coupons.',
          builder: (context, all) {
            final active = [
              for (final c in all)
                if (c.state == CouponState.active) c,
            ];
            final used = [
              for (final c in all)
                if (c.state != CouponState.active) c,
            ];
            final shown = _tab == 0 ? active : used;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                UnderlineTabs(
                  labels: [
                    'Active (${active.length})',
                    'Used (${used.length})',
                  ],
                  index: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
                const SizedBox(height: 12),
                if (shown.isEmpty)
                  EmptyState(
                    icon: AppIcons.ticket,
                    message: _tab == 0
                        ? 'No active coupons.\nUnlock one with your coins.'
                        : 'No used coupons yet.',
                  )
                else
                  for (final c in shown) _MyCouponCard(coupon: c),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MyCouponCard extends StatelessWidget {
  const _MyCouponCard({required this.coupon});

  final Coupon coupon;

  @override
  Widget build(BuildContext context) {
    final c = coupon;
    final (bg, fg) = couponTierColors(c.discountPercent);
    final used = c.state != CouponState.active;
    return Semantics(
      button: true,
      label:
          '${c.title} at ${c.designerName}, '
          '${used ? c.state.name : 'show QR'}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push(AppRoutes.userCoupon(c.id)),
        child: _cardBody(c, bg, fg, used),
      ),
    );
  }

  Widget _cardBody(Coupon c, Color bg, Color fg, bool used) {
    return Opacity(
      opacity: used ? 0.6 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border(left: BorderSide(color: fg, width: 4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              c.title,
              style: AppText.heading(
                size: 22,
                weight: FontWeight.w700,
                color: fg,
              ),
            ),
            Text(
              'Min. order ${Formatters.rupees(c.minOrder)}',
              style: AppText.body(size: 12, color: fg),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                ClipOval(child: AppImage(c.logoUrl, width: 32, height: 32)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    c.designerName,
                    style: AppText.body(
                      size: 13,
                      weight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _PassStub(coupon: c),
          ],
        ),
      ),
    );
  }
}

/// Bottom of a My Coupons card: code and ID, and Show QR (or when it was
/// used / expired).
class _PassStub extends StatelessWidget {
  const _PassStub({required this.coupon});

  final Coupon coupon;

  @override
  Widget build(BuildContext context) {
    final c = coupon;
    final active = c.state == CouponState.active;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppDecor.cardShadows,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.code ?? '',
                  style: AppText.body(
                    size: 13.5,
                    weight: FontWeight.w700,
                    color: active ? AppColors.textPrimary : AppColors.textHint,
                  ).copyWith(letterSpacing: 0.8),
                ),
                Text(
                  c.redemptionId ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 11.5,
                    weight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ).copyWith(letterSpacing: 1),
                ),
                const SizedBox(height: 2),
                Text(switch (c.state) {
                  CouponState.used =>
                    'Redeemed on ${Formatters.dateMedium(c.usedAt ?? c.validUntil)}',
                  CouponState.expired =>
                    'Expired on ${Formatters.dateMedium(c.validUntil)}',
                  _ => 'Valid till ${Formatters.dateMedium(c.validUntil)}',
                }, style: AppText.body(size: 11, color: AppColors.textHint)),
              ],
            ),
          ),
          if (active)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppIcon(
                    AppIcons.qrCode,
                    size: 15,
                    color: AppColors.onPrimary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Show QR',
                    style: AppText.body(
                      size: 12,
                      weight: FontWeight.w600,
                      color: AppColors.onPrimary,
                    ),
                  ),
                ],
              ),
            )
          else
            const AppIcon(
              AppIcons.chevronRight,
              size: 18,
              color: AppColors.textHint,
            ),
        ],
      ),
    );
  }
}

/// Two or more text tabs with a green underline on the current one.
class UnderlineTabs extends StatelessWidget {
  const UnderlineTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          for (final (i, label) in labels.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                label: label,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => onChanged(i),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: i == index
                              ? AppColors.primary
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 13,
                        weight: i == index ? FontWeight.w700 : FontWeight.w500,
                        color: i == index
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
