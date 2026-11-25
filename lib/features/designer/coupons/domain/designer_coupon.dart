/// Where a designer's coupon is: customers can unlock it, it is switched
/// off, or its date has passed.
enum DesignerCouponStatus {
  active('Active'),
  paused('Paused'),
  expired('Expired');

  const DesignerCouponStatus(this.label);

  final String label;
}

/// A discount the designer offers to customers for coins earned on their
/// posts and reels, e.g. 20% off on orders over ₹11,999 for 100 coins.
class DesignerCoupon {
  const DesignerCoupon({
    required this.id,
    required this.code,
    required this.discountPercent,
    required this.minOrder,
    required this.costCoins,
    required this.validUntil,
    required this.status,
    this.applicableOn = '',
    this.unlockedCount = 0,
    this.redeemedCount = 0,
  });

  final String id;

  /// What the customer shows at the store, e.g. "AARNA20".
  final String code;
  final int discountPercent;

  /// Minimum order in rupees (0 = no minimum).
  final num minOrder;

  /// Coins a customer spends to unlock it.
  final int costCoins;

  /// Last day it can be unlocked and used.
  final DateTime validUntil;
  final DesignerCouponStatus status;

  /// Empty = all collections.
  final String applicableOn;

  /// Customers who unlocked it / used it at the store.
  final int unlockedCount;
  final int redeemedCount;

  String get title => '$discountPercent% OFF';
}

/// What the Create / Edit Coupon form sends.
class CouponDraft {
  const CouponDraft({
    required this.discountPercent,
    required this.minOrder,
    required this.costCoins,
    required this.validUntil,
    this.applicableOn = '',
    this.active = true,
  });

  final int discountPercent;
  final num minOrder;
  final int costCoins;
  final DateTime validUntil;
  final String applicableOn;

  /// false = saved but hidden from customers.
  final bool active;
}

/// Limits shared by the form and the (mock) server.
const minCouponPercent = 1;
const maxCouponPercent = 90;
const minCouponCoins = 1;
const maxCouponCoins = 10000;
const maxCouponMinOrder = 1000000;
const maxCouponApplicableOn = 80;

/// Furthest a coupon can be valid from today.
const maxCouponValidity = Duration(days: 365);

/// The coupon is gone (deleted elsewhere) or not this designer's.
class CouponNotFoundException implements Exception {
  const CouponNotFoundException(this.id);

  final String id;
}

/// Where one customer's unlocked coupon is, as the store sees it.
enum RedemptionStatus { ready, used, expired }

/// One customer's unlocked coupon, found by scanning their QR or typing
/// their redemption ID at the counter.
class CouponRedemption {
  const CouponRedemption({
    required this.id,
    required this.customerName,
    required this.code,
    required this.discountPercent,
    required this.minOrder,
    required this.validUntil,
    required this.applicableOn,
    required this.unlockedAt,
    required this.status,
    this.usedAt,
    this.billAmount,
  });

  /// e.g. "FLZ-M8RT-3VX7" ([RedemptionId]): random, with a check
  /// character, unique per customer and unlock.
  final String id;
  final String customerName;

  /// The offer's code, the same for every customer, e.g. "AARNA20".
  final String code;
  final int discountPercent;
  final num minOrder;
  final DateTime validUntil;
  final String applicableOn;
  final DateTime unlockedAt;
  final RedemptionStatus status;

  /// Set once redeemed.
  final DateTime? usedAt;
  final num? billAmount;

  String get title => '$discountPercent% OFF';

  /// Discount on [bill], in whole rupees.
  int discountOn(num bill) => (bill * discountPercent / 100).round();
}

/// Highest bill the counter accepts (typing slip guard).
const maxRedeemBill = 10000000;

/// Lookup or redeem refused; [message] is safe to show.
class RedemptionException implements Exception {
  const RedemptionException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The signed-in designer's coupons. Mock now, backend later.
abstract interface class DesignerCouponRepository {
  /// Active first, then paused, then expired.
  Future<List<DesignerCoupon>> loadCoupons();

  Future<DesignerCoupon> loadCoupon(String id);

  Future<DesignerCoupon> createCoupon(CouponDraft draft);

  /// New terms apply to new unlocks; coupons customers already unlocked
  /// keep the terms they unlocked.
  Future<DesignerCoupon> updateCoupon(String id, CouponDraft draft);

  /// Shows or hides the coupon for customers.
  Future<DesignerCoupon> setActive(String id, {required bool active});

  /// Customers can no longer unlock it; unlocked ones stay usable.
  Future<void> deleteCoupon(String id);

  /// A customer's coupon by the scanned QR token or typed redemption ID
  /// ([RedeemQr.parse] first). Throws [RedemptionException] when there is
  /// none, or it belongs to another store.
  Future<CouponRedemption> findRedemption(String tokenOrId);

  /// Marks that customer's coupon used for a bill of [billAmount] rupees.
  /// Throws [RedemptionException] (already used, expired, bill under the
  /// minimum order).
  Future<CouponRedemption> redeem(
    String redemptionId, {
    required num billAmount,
  });

  /// Coupons redeemed at this store, latest first.
  Future<List<CouponRedemption>> loadRedemptions();
}
