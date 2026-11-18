import 'dart:async';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/services.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_animations.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../domain/wallet.dart';
import 'coin_widgets.dart';

/// Likes earn coins. Every like on a reel or feed post calls [onLiked]:
/// the wallet adds 1 coin from that designer (once per post / reel), and
/// the **first** coin earned after the app starts shows the "+1 Coin
/// Earned!" popup. Later likes only play the normal like animation while
/// the coins keep going into the wallet. The flag lives in memory, so
/// closing the app fully and opening it again shows the popup once more.
abstract final class LikeRewards {
  static bool _celebratedThisRun = false;

  /// Tests: behave like a fresh app start.
  @visibleForTesting
  static void resetRun() => _celebratedThisRun = false;

  static bool get celebratedThisRun => _celebratedThisRun;

  /// Never throws: coins are a bonus and must never block or undo a like.
  /// `true` = the "+1 Coin Earned!" popup was shown for this like (screens
  /// then skip their own like animation).
  static Future<bool> onLiked(
    BuildContext context, {
    required String designerId,
    required String contentId,
    required bool isReel,
  }) async {
    try {
      final result = await Services.instance.wallet.earnForLike(
        designerId: designerId,
        contentId: contentId,
        isReel: isReel,
      );
      if (result.earned <= 0 || _celebratedThisRun || !context.mounted) {
        return false;
      }
      _celebratedThisRun = true;
      unawaited(showCoinEarned(context, result));
      return true;
    } catch (_) {
      // Wallet unreachable: the like still stands; nothing to show.
      return false;
    }
  }
}

/// "+1 Coin Earned!" popup (reference screen 2): a coin pops and spins in
/// with twinkling sparkles; View Wallet opens My Wallet. Tap outside to
/// keep watching.
Future<void> showCoinEarned(BuildContext context, EarnResult result) {
  HapticFeedback.mediumImpact();
  final router = GoRouter.of(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: AppColors.scrim,
    transitionDuration: const Duration(milliseconds: 260),
    transitionBuilder: (context, a, _, child) => FadeTransition(
      opacity: a,
      child: ScaleTransition(
        scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
        child: child,
      ),
    ),
    pageBuilder: (dialog, _, _) => Center(
      child: _CoinEarnedCard(
        result: result,
        onWallet: () {
          Navigator.of(dialog).pop();
          router.go(AppRoutes.userCoins);
        },
      ),
    ),
  );
}

class _CoinEarnedCard extends StatefulWidget {
  const _CoinEarnedCard({required this.result, required this.onWallet});

  final EarnResult result;
  final VoidCallback onWallet;

  @override
  State<_CoinEarnedCard> createState() => _CoinEarnedCardState();
}

class _CoinEarnedCardState extends State<_CoinEarnedCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_c.isAnimating && _c.value == 0) {
      AppAnimations.reduceMotion(context) ? _c.value = 1 : _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    return Semantics(
      liveRegion: true,
      label: 'Plus ${r.earned} coin earned from ${r.designerName}',
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: math.min(MediaQuery.sizeOf(context).width - 64, 300),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 110,
                width: 160,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final t = _c.value;
                    // Pops in with an overshoot while turning twice.
                    final pop = Curves.elasticOut.transform(
                      (t / 0.7).clamp(0.0, 1.0),
                    );
                    final spin = Curves.easeOutCubic.transform(
                      (t / 0.8).clamp(0.0, 1.0),
                    );
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        for (var i = 0; i < 6; i++) _Sparkle(index: i, t: t),
                        Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.002)
                            ..rotateY(spin * math.pi * 4)
                            ..scaleByDouble(pop, pop, 1, 1),
                          child: const CoinBadge(size: 76),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '+${r.earned} Coin Earned!',
                style: AppText.heading(
                  size: 24,
                  weight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'You earned ${r.earned} coin from',
                textAlign: TextAlign.center,
                style: AppText.body(size: 13, color: AppColors.textSecondary),
              ),
              Text(
                r.designerName,
                textAlign: TextAlign.center,
                style: AppText.body(
                  size: 14,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Use your coins for coupons at their store.',
                textAlign: TextAlign.center,
                style: AppText.body(size: 11, color: AppColors.textHint),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: widget.onWallet,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'View Wallet',
                    style: AppText.body(
                      size: 15,
                      weight: FontWeight.w600,
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A gold twinkle around the coin.
class _Sparkle extends StatelessWidget {
  const _Sparkle({required this.index, required this.t});

  final int index;
  final double t;

  @override
  Widget build(BuildContext context) {
    final angle = index * math.pi / 3 + math.pi / 6;
    final start = 0.2 + index * 0.06;
    final p = ((t - start) / 0.5).clamp(0.0, 1.0);
    final dist = 30 + 26 * Curves.easeOut.transform(p);
    final opacity = p == 0 ? 0.0 : math.sin(p * math.pi);
    return Transform.translate(
      offset: Offset(math.cos(angle) * dist, math.sin(angle) * dist * 0.8),
      child: Opacity(
        opacity: opacity,
        child: Container(
          width: index.isEven ? 7 : 5,
          height: index.isEven ? 7 : 5,
          decoration: const BoxDecoration(
            color: AppColors.secondaryFill,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
