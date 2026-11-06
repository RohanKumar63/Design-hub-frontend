import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../../../core/mock/mock_coupon_offers.dart';
import '../../../../core/utils/formatters.dart';
import '../domain/designer_coupon.dart';

/// The signed-in designer's coupons, read and edited straight in
/// [MockCouponOffers], so a coupon created here is the one customers see
/// in their wallet. Checks the same rules the server would.
class MockDesignerCouponRepository implements DesignerCouponRepository {
  const MockDesignerCouponRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  String get _designerId => MockBackend.currentDesignerId;

  Future<void> _guard([int ms = 400]) async {
    await fakeDelay(ms);
    if (simulateError) throw Exception('Mock error');
  }

  MockCouponOffer _own(String id) {
    final o = MockCouponOffers.byId(id);
    if (o == null || o.designerId != _designerId) {
      throw CouponNotFoundException(id);
    }
    return o;
  }

  @override
  Future<List<DesignerCoupon>> loadCoupons() async {
    await _guard();
    if (simulateEmpty) return const [];
    final now = DateTime.now();
    final list =
        [for (final o in MockCouponOffers.of(_designerId)) _map(o, now)]
          ..sort((a, b) {
            final s = a.status.index.compareTo(b.status.index);
            return s != 0 ? s : a.costCoins.compareTo(b.costCoins);
          });
    return list;
  }

  @override
  Future<DesignerCoupon> loadCoupon(String id) async {
    await _guard(250);
    return _map(_own(id), DateTime.now());
  }

  @override
  Future<DesignerCoupon> createCoupon(CouponDraft draft) async {
    await _guard(600);
    _check(draft);
    final offer = MockCouponOffer(
      id: MockCouponOffers.newId(_designerId),
      designerId: _designerId,
      code: MockCouponOffers.uniqueCode(_designerId, draft.discountPercent),
      percent: draft.discountPercent,
      minOrder: draft.minOrder,
      cost: draft.costCoins,
      validUntil: _endOfDay(draft.validUntil),
      applicableOn: draft.applicableOn.trim(),
      active: draft.active,
    );
    MockCouponOffers.add(offer);
    return _map(offer, DateTime.now());
  }

  @override
  Future<DesignerCoupon> updateCoupon(String id, CouponDraft draft) async {
    await _guard(600);
    _check(draft);
    final old = _own(id);
    final offer = MockCouponOffer(
      id: id,
      designerId: old.designerId,
      code: old.percent == draft.discountPercent
          ? old.code
          : MockCouponOffers.uniqueCode(
              old.designerId,
              draft.discountPercent,
              except: id,
            ),
      percent: draft.discountPercent,
      minOrder: draft.minOrder,
      cost: draft.costCoins,
      validUntil: _endOfDay(draft.validUntil),
      applicableOn: draft.applicableOn.trim(),
      active: draft.active,
      unlocked: old.unlocked,
      redeemed: old.redeemed,
    );
    MockCouponOffers.replace(offer);
    return _map(offer, DateTime.now());
  }

  @override
  Future<DesignerCoupon> setActive(String id, {required bool active}) async {
    await _guard(250);
    final o = _own(id);
    final offer = MockCouponOffer(
      id: o.id,
      designerId: o.designerId,
      code: o.code,
      percent: o.percent,
      minOrder: o.minOrder,
      cost: o.cost,
      validUntil: o.validUntil,
      applicableOn: o.applicableOn,
      active: active,
      unlocked: o.unlocked,
      redeemed: o.redeemed,
    );
    MockCouponOffers.replace(offer);
    return _map(offer, DateTime.now());
  }

  @override
  Future<void> deleteCoupon(String id) async {
    await _guard(250);
    _own(id);
    MockCouponOffers.remove(id);
  }

  @override
  Future<CouponRedemption> findRedemption(String tokenOrId) async {
    await _guard(350);
    return _redemption(_ownRedemption(tokenOrId), DateTime.now());
  }

  @override
  Future<CouponRedemption> redeem(
    String redemptionId, {
    required num billAmount,
  }) async {
    await _guard(600);
    final r = _ownRedemption(redemptionId);
    final now = DateTime.now();
    final current = _redemption(r, now);
    switch (current.status) {
      case RedemptionStatus.used:
        throw const RedemptionException('This coupon was already redeemed.');
      case RedemptionStatus.expired:
        throw const RedemptionException('This coupon has expired.');
      case RedemptionStatus.ready:
        break;
    }
    if (billAmount <= 0 || billAmount > maxRedeemBill) {
      throw const RedemptionException('Enter a valid bill amount.');
    }
    if (billAmount < r.minOrder) {
      throw RedemptionException(
        'The bill must be at least ${Formatters.rupees(r.minOrder)} '
        'for this coupon.',
      );
    }
    r
      ..usedAt = now
      ..billAmount = billAmount;
    MockCouponOffers.byId(r.offerId)?.redeemed++;
    return _redemption(r, now);
  }

  @override
  Future<List<CouponRedemption>> loadRedemptions() async {
    await _guard(300);
    if (simulateEmpty) return const [];
    final now = DateTime.now();
    return [
      for (final r in MockCouponOffers.redeemedAt(_designerId))
        _redemption(r, now),
    ];
  }

  MockRedemption _ownRedemption(String tokenOrId) {
    final r = MockCouponOffers.findRedemption(tokenOrId);
    if (r == null) {
      throw const RedemptionException(
        'No coupon found. Check the ID and try again.',
      );
    }
    if (r.designerId != _designerId) {
      throw const RedemptionException(
        'This coupon is for another store, so it cannot be used here.',
      );
    }
    return r;
  }

  // ---- "Server" rules and mapping ----

  static CouponRedemption _redemption(MockRedemption r, DateTime now) =>
      CouponRedemption(
        id: r.id,
        customerName: r.customerName,
        code: r.code,
        discountPercent: r.percent,
        minOrder: r.minOrder,
        validUntil: r.validUntil,
        applicableOn: r.applicableOn,
        unlockedAt: r.unlockedAt,
        status: r.used
            ? RedemptionStatus.used
            : !r.validUntil.isAfter(now)
            ? RedemptionStatus.expired
            : RedemptionStatus.ready,
        usedAt: r.usedAt,
        billAmount: r.billAmount,
      );

  static void _check(CouponDraft d) {
    if (d.discountPercent < minCouponPercent ||
        d.discountPercent > maxCouponPercent) {
      throw ArgumentError('Invalid discount');
    }
    if (d.minOrder < 0 || d.minOrder > maxCouponMinOrder) {
      throw ArgumentError('Invalid minimum order');
    }
    if (d.costCoins < minCouponCoins || d.costCoins > maxCouponCoins) {
      throw ArgumentError('Invalid coin cost');
    }
    final today = DateTime.now();
    final day = DateTime(
      d.validUntil.year,
      d.validUntil.month,
      d.validUntil.day,
    );
    if (!day.isAfter(DateTime(today.year, today.month, today.day)) ||
        day.isAfter(today.add(maxCouponValidity))) {
      throw ArgumentError('Invalid end date');
    }
    if (d.applicableOn.length > maxCouponApplicableOn) {
      throw ArgumentError('Invalid "applies to"');
    }
  }

  /// Valid through the whole last day.
  static DateTime _endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59);

  static DesignerCoupon _map(MockCouponOffer o, DateTime now) => DesignerCoupon(
    id: o.id,
    code: o.code,
    discountPercent: o.percent,
    minOrder: o.minOrder,
    costCoins: o.cost,
    validUntil: o.validUntil,
    status: o.expiredAt(now)
        ? DesignerCouponStatus.expired
        : o.active
        ? DesignerCouponStatus.active
        : DesignerCouponStatus.paused,
    applicableOn: o.applicableOn,
    unlockedCount: o.unlocked,
    redeemedCount: o.redeemed,
  );
}
