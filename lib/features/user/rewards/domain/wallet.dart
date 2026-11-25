/// Coins and coupons.
///
/// A customer earns coins **per designer** by liking that designer's posts
/// and reels (1 coin per post / reel, once each), and spends them on that
/// designer's coupons. Every customer who unlocks a coupon sees the same
/// code (e.g. "AARNA20"), plus their own redemption ID and QR, which the
/// store scans to redeem just that customer's coupon.
library;

/// Coins the customer holds from one designer (My Wallet → By Designer).
class DesignerCoins {
  const DesignerCoins({
    required this.designerId,
    required this.designerName,
    required this.coins,
    this.logoUrl,
    this.coverUrl,
    this.category = '',
  });

  final String designerId;
  final String designerName;
  final int coins;
  final String? logoUrl;

  /// Header picture on the designer's wallet page.
  final String? coverUrl;

  /// e.g. "Bridal, Festive & Custom Design".
  final String category;
}

/// Why coins moved.
enum CoinMove { likeReel, likePost, unlockCoupon }

/// One line of coin activity. Negative [coins] = spent.
class CoinActivity {
  const CoinActivity({
    required this.move,
    required this.designerId,
    required this.designerName,
    required this.title,
    required this.coins,
    required this.date,
  });

  final CoinMove move;
  final String designerId;
  final String designerName;

  /// e.g. "Liked a reel", "Unlocked 10% OFF".
  final String title;
  final int coins;
  final DateTime date;
}

/// Everything My Wallet shows.
class WalletSummary {
  const WalletSummary({
    required this.totalCoins,
    required this.byDesigner,
    required this.activity,
    required this.activeCoupons,
  });

  final int totalCoins;

  /// Most coins first.
  final List<DesignerCoins> byDesigner;

  /// Newest first.
  final List<CoinActivity> activity;

  /// Unlocked, not yet used coupons (the My Coupons badge).
  final int activeCoupons;
}

/// Where a coupon is in its life.
enum CouponState { available, active, used, expired }

/// A designer's discount the customer can unlock with that designer's
/// coins and redeem at the store.
class Coupon {
  const Coupon({
    required this.id,
    required this.designerId,
    required this.designerName,
    required this.discountPercent,
    required this.minOrder,
    required this.costCoins,
    required this.validUntil,
    required this.state,
    this.applicableOn = 'All collections',
    this.code,
    this.redemptionId,
    this.qrToken,
    this.usedAt,
    this.logoUrl,
    this.imageUrl,
    this.category = '',
  });

  final String id;
  final String designerId;
  final String designerName;
  final int discountPercent;

  /// Minimum order in rupees.
  final num minOrder;

  /// Coins needed to unlock it.
  final int costCoins;
  final DateTime validUntil;
  final CouponState state;
  final String applicableOn;

  /// The offer's code, the same for every customer; `null` until unlocked.
  final String? code;

  /// This customer's own unlock, e.g. "FLZ-M8RT-3VX7"; `null` until
  /// unlocked.
  /// Printed under the QR so staff can type it if the camera fails.
  final String? redemptionId;

  /// Secret in the QR ([RedeemQr]); `null` until unlocked.
  final String? qrToken;

  /// When the store redeemed it.
  final DateTime? usedAt;
  final String? logoUrl;
  final String? imageUrl;
  final String category;

  String get title => '$discountPercent% OFF';
}

/// One designer's wallet page: coins from them, their coupons and the
/// coin activity with them.
class DesignerWallet {
  const DesignerWallet({
    required this.coins,
    required this.coupons,
    required this.activity,
  });

  final DesignerCoins coins;

  /// Coupons that can still be unlocked, cheapest first.
  final List<Coupon> coupons;
  final List<CoinActivity> activity;
}

/// What a like earned.
class EarnResult {
  const EarnResult({
    required this.earned,
    required this.designerName,
    required this.designerCoins,
  });

  /// Coins added by this like (0 = this post / reel already paid out).
  final int earned;
  final String designerName;

  /// The new balance with this designer.
  final int designerCoins;
}

/// Unlock refused (not enough coins, already unlocked, expired); [message]
/// is safe to show.
class CouponException implements Exception {
  const CouponException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The customer's coins and coupons. Mock now, backend later.
abstract interface class WalletRepository {
  Future<WalletSummary> loadWallet();
  Future<DesignerWallet> loadDesignerWallet(String designerId);
  Future<Coupon> loadCoupon(String couponId);

  /// The customer liked a post or reel: 1 coin from its designer, once
  /// per post / reel (the server checks, so like / unlike cannot farm).
  Future<EarnResult> earnForLike({
    required String designerId,
    required String contentId,
    required bool isReel,
  });

  /// Spends that designer's coins; returns the coupon with its code.
  /// Throws [CouponException].
  Future<Coupon> unlockCoupon(String couponId);

  /// Unlocked coupons (active and used), newest first.
  Future<List<Coupon>> loadMyCoupons();
}
