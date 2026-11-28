import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../domain/designer_coupon.dart';

/// Designer store coupons and counter redemptions against the backend API:
/// - `GET /api/designer/coupons`
/// - `GET /api/designer/coupons/:id`
/// - `POST /api/designer/coupons`
/// - `PUT /api/designer/coupons/:id`
/// - `PATCH /api/designer/coupons/:id`
/// - `DELETE /api/designer/coupons/:id`
/// - `GET /api/designer/redemptions/lookup?q=`
/// - `POST /api/designer/redemptions/:id/redeem`
/// - `GET /api/designer/redemptions?status=used`
class ApiDesignerCouponRepository implements DesignerCouponRepository {
  ApiDesignerCouponRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<DesignerCoupon>> loadCoupons() async {
    final json = await _api.get('/api/designer/coupons');
    final list = switch (json) {
      final List l => [
        for (final item in l)
          if (item is Map<String, dynamic>) ApiMap(item),
      ],
      _ => _unwrap(json).list(['coupons', 'items']),
    };
    return [for (final c in list) _coupon(c)];
  }

  @override
  Future<DesignerCoupon> loadCoupon(String id) async {
    try {
      final json = await _api.get('/api/designer/coupons/$id');
      final m = _unwrap(json);
      final c = m.any(['coupon']) is Map<String, dynamic>
          ? m.unwrap('coupon')
          : m;
      return _coupon(c, fallbackId: id);
    } on ApiException catch (e) {
      if (e.status == 404) throw CouponNotFoundException(id);
      rethrow;
    }
  }

  @override
  Future<DesignerCoupon> createCoupon(CouponDraft draft) async {
    final json = await _api.post(
      '/api/designer/coupons',
      body: _draftBody(draft),
    );
    final m = _unwrap(json);
    final c = m.any(['coupon']) is Map<String, dynamic>
        ? m.unwrap('coupon')
        : m;
    return _coupon(c);
  }

  @override
  Future<DesignerCoupon> updateCoupon(String id, CouponDraft draft) async {
    try {
      final json = await _api.put(
        '/api/designer/coupons/$id',
        body: _draftBody(draft),
      );
      final m = _unwrap(json);
      final c = m.any(['coupon']) is Map<String, dynamic>
          ? m.unwrap('coupon')
          : m;
      return _coupon(c, fallbackId: id);
    } on ApiException catch (e) {
      if (e.status == 404) throw CouponNotFoundException(id);
      rethrow;
    }
  }

  @override
  Future<DesignerCoupon> setActive(String id, {required bool active}) async {
    try {
      final json = await _api.patch(
        '/api/designer/coupons/$id',
        body: {'active': active},
      );
      final m = _unwrap(json);
      final c = m.any(['coupon']) is Map<String, dynamic>
          ? m.unwrap('coupon')
          : m;
      return _coupon(c, fallbackId: id);
    } on ApiException catch (e) {
      if (e.status == 404) throw CouponNotFoundException(id);
      rethrow;
    }
  }

  @override
  Future<void> deleteCoupon(String id) async {
    try {
      await _api.delete('/api/designer/coupons/$id');
    } on ApiException catch (e) {
      if (e.status == 404) throw CouponNotFoundException(id);
      rethrow;
    }
  }

  @override
  Future<CouponRedemption> findRedemption(String tokenOrId) async {
    try {
      final json = await _api.get(
        '/api/designer/redemptions/lookup',
        query: {'q': tokenOrId},
      );
      final m = _unwrap(json);
      final r = m.any(['redemption']) is Map<String, dynamic>
          ? m.unwrap('redemption')
          : m;
      return _redemption(r);
    } on ApiException catch (e) {
      throw RedemptionException(e.message);
    }
  }

  @override
  Future<CouponRedemption> redeem(
    String redemptionId, {
    required num billAmount,
  }) async {
    try {
      final json = await _api.post(
        '/api/designer/redemptions/${Uri.encodeComponent(redemptionId)}/redeem',
        body: {'billAmount': billAmount},
      );
      final m = _unwrap(json);
      final r = m.any(['redemption']) is Map<String, dynamic>
          ? m.unwrap('redemption')
          : m;
      return _redemption(r, fallbackId: redemptionId);
    } on ApiException catch (e) {
      throw RedemptionException(e.message);
    }
  }

  @override
  Future<List<CouponRedemption>> loadRedemptions() async {
    final json = await _api.get(
      '/api/designer/redemptions',
      query: const {'status': 'used'},
    );
    final list = switch (json) {
      final List l => [
        for (final item in l)
          if (item is Map<String, dynamic>) ApiMap(item),
      ],
      _ => _unwrap(json).list(['redemptions', 'items']),
    };
    return [for (final r in list) _redemption(r)];
  }

  static ApiMap _unwrap(Object? json) {
    if (json is! Map<String, dynamic>) return ApiMap(const {});
    return ApiMap(json).unwrap('data');
  }

  static Map<String, Object> _draftBody(CouponDraft d) {
    final end = DateTime(
      d.validUntil.year,
      d.validUntil.month,
      d.validUntil.day,
      23,
      59,
      59,
    );
    return {
      'discountPercent': d.discountPercent,
      'minOrder': d.minOrder,
      'costCoins': d.costCoins,
      'validUntil': end.toUtc().toIso8601String(),
      'applicableOn': d.applicableOn.trim(),
      'active': d.active,
    };
  }

  static DesignerCoupon _coupon(ApiMap m, {String fallbackId = ''}) {
    final rawStatus = m.str(['status']).toLowerCase();
    final status = switch (rawStatus) {
      'paused' => DesignerCouponStatus.paused,
      'expired' => DesignerCouponStatus.expired,
      'active' => DesignerCouponStatus.active,
      _ => m.any(['active']) == false
          ? DesignerCouponStatus.paused
          : DesignerCouponStatus.active,
    };
    return DesignerCoupon(
      id: m.str(['id', 'couponId'], fallbackId),
      code: m.str(['code']),
      discountPercent: m.number(['discountPercent', 'percent']).toInt(),
      minOrder: m.number(['minOrder']),
      costCoins: m.number(['costCoins', 'cost']).toInt(),
      validUntil: m.date(['validUntil']) ?? DateTime.now(),
      status: status,
      applicableOn: m.str(['applicableOn']),
      unlockedCount: m.number(['unlockedCount']).toInt(),
      redeemedCount: m.number(['redeemedCount']).toInt(),
    );
  }

  static CouponRedemption _redemption(ApiMap m, {String fallbackId = ''}) {
    final status = switch (m.str(['status']).toLowerCase()) {
      'used' => RedemptionStatus.used,
      'expired' => RedemptionStatus.expired,
      _ => RedemptionStatus.ready,
    };
    return CouponRedemption(
      id: m.str(['id', 'redemptionId'], fallbackId),
      customerName: m.str(['customerName', 'userName'], 'Customer'),
      code: m.str(['code']),
      discountPercent: m.number(['discountPercent', 'percent']).toInt(),
      minOrder: m.number(['minOrder']),
      validUntil: m.date(['validUntil']) ?? DateTime.now(),
      applicableOn: m.str(['applicableOn']),
      unlockedAt: m.date(['unlockedAt']) ?? DateTime.now(),
      status: status,
      usedAt: m.date(['usedAt']),
      billAmount: m.any(['billAmount']) as num?,
    );
  }
}
