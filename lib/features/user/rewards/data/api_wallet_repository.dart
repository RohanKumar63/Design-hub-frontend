import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../domain/wallet.dart';

/// Customer coins, designer wallets and coupons against the backend API:
/// - `GET /api/me/wallet`
/// - `GET /api/me/wallet/designers/:designerId`
/// - `GET /api/coupons/:couponId`
/// - `POST /api/coupons/:couponId/unlock`
/// - `GET /api/me/coupons`
/// - `POST /api/me/wallet/earn` (or captures `earned` returned by
///   `PUT /api/stores/:designerId/posts/:postId/like` to avoid a duplicate call).
class ApiWalletRepository implements WalletRepository {
  ApiWalletRepository(this._api);

  final ApiClient _api;

  /// Latest earn result returned inline by a like request, keyed by contentId.
  static final Map<String, EarnResult> _recentLikeEarns = {};

  /// Captures `{ earned, designerName, designerCoins }` when returned directly
  /// by `PUT /api/stores/:designerId/posts/:postId/like`.
  static void recordLikeEarn(String contentId, Object? json) {
    if (json is! Map<String, dynamic>) return;
    final m = ApiMap(json).unwrap('data');
    if (m.any(['earned']) == null) return;
    _recentLikeEarns[contentId] = EarnResult(
      earned: m.number(['earned']).toInt(),
      designerName: m.str(['designerName']),
      designerCoins: m.number(['designerCoins']).toInt(),
    );
  }

  @override
  Future<WalletSummary> loadWallet() async {
    try {
      final json = await _api.get('/api/me/wallet');
      final m = _unwrap(json);
      return WalletSummary(
        totalCoins: m.number(['totalCoins', 'coins']).toInt(),
        byDesigner: [
          for (final d in m.list(['byDesigner', 'designers'])) _designerCoins(d),
        ],
        activity: [
          for (final a in m.list(['activity'])) _activity(a),
        ],
        activeCoupons: m.number(['activeCoupons']).toInt(),
      );
    } on ApiException catch (e) {
      throw CouponException(e.message);
    }
  }

  @override
  Future<DesignerWallet> loadDesignerWallet(String designerId) async {
    try {
      final json = await _api.get('/api/me/wallet/designers/$designerId');
      final m = _unwrap(json);
      return DesignerWallet(
        coins: _designerCoins(
          m.unwrap('coins'),
          fallbackDesignerId: designerId,
        ),
        coupons: [
          for (final c in m.list(['coupons'])) _coupon(c),
        ],
        activity: [
          for (final a in m.list(['activity'])) _activity(a),
        ],
      );
    } on ApiException catch (e) {
      throw CouponException(e.message);
    }
  }

  @override
  Future<Coupon> loadCoupon(String couponId) async {
    try {
      final json = await _api.get('/api/coupons/$couponId');
      final m = _unwrap(json);
      final c = m.any(['coupon']) is Map<String, dynamic>
          ? m.unwrap('coupon')
          : m;
      return _coupon(c, fallbackId: couponId);
    } on ApiException catch (e) {
      throw CouponException(e.message);
    }
  }

  @override
  Future<EarnResult> earnForLike({
    required String designerId,
    required String contentId,
    required bool isReel,
  }) async {
    final cached = _recentLikeEarns.remove(contentId);
    if (cached != null) return cached;
    final json = await _api.post(
      '/api/me/wallet/earn',
      body: {
        'designerId': designerId,
        'contentId': contentId,
        'isReel': isReel,
      },
    );
    final m = _unwrap(json);
    return EarnResult(
      earned: m.number(['earned']).toInt(),
      designerName: m.str(['designerName']),
      designerCoins: m.number(['designerCoins']).toInt(),
    );
  }

  @override
  Future<Coupon> unlockCoupon(String couponId) async {
    try {
      final json = await _api.post('/api/coupons/$couponId/unlock');
      final m = _unwrap(json);
      final c = m.any(['coupon']) is Map<String, dynamic>
          ? m.unwrap('coupon')
          : m;
      return _coupon(c, fallbackId: couponId);
    } on ApiException catch (e) {
      throw CouponException(e.message);
    }
  }

  @override
  Future<List<Coupon>> loadMyCoupons() async {
    try {
      final json = await _api.get('/api/me/coupons');
      final list = switch (json) {
        final List l => [
          for (final item in l)
            if (item is Map<String, dynamic>) ApiMap(item),
        ],
        _ => _unwrap(json).list(['coupons', 'items']),
      };
      return [for (final c in list) _coupon(c)];
    } on ApiException catch (e) {
      throw CouponException(e.message);
    }
  }

  static ApiMap _unwrap(Object? json) {
    if (json is! Map<String, dynamic>) return ApiMap(const {});
    return ApiMap(json).unwrap('data');
  }

  static DesignerCoins _designerCoins(
    ApiMap m, {
    String fallbackDesignerId = '',
  }) => DesignerCoins(
    designerId: m.str(['designerId', 'id'], fallbackDesignerId),
    designerName: m.str(['designerName', 'businessName', 'storeName', 'name']),
    coins: m.number(['coins', 'balance']).toInt(),
    logoUrl: m.strOrNull(['logoUrl', 'profilePhotoUrl', 'avatarUrl']),
    coverUrl: m.strOrNull(['coverUrl', 'profileBannerUrl', 'bannerUrl']),
    category: m.str(['category']),
  );

  static CoinActivity _activity(ApiMap m) {
    final move = switch (m.str(['move', 'type'])) {
      'likeReel' => CoinMove.likeReel,
      'unlockCoupon' => CoinMove.unlockCoupon,
      _ => CoinMove.likePost,
    };
    return CoinActivity(
      move: move,
      designerId: m.str(['designerId']),
      designerName: m.str(['designerName', 'businessName', 'storeName']),
      title: m.str(['title']),
      coins: m.number(['coins']).toInt(),
      date: m.date(['date', 'createdAt']) ?? DateTime.now(),
    );
  }

  static Coupon _coupon(ApiMap m, {String fallbackId = ''}) {
    final state = switch (m.str(['state', 'status']).toLowerCase()) {
      'active' || 'ready' => CouponState.active,
      'used' => CouponState.used,
      'expired' => CouponState.expired,
      _ => CouponState.available,
    };
    final applicable = m.str(['applicableOn']).trim();
    return Coupon(
      id: m.str(['offerId', 'couponId', 'id'], fallbackId),
      designerId: m.str(['designerId']),
      designerName: m.str(['designerName', 'businessName', 'storeName']),
      discountPercent: m.number(['discountPercent', 'percent']).toInt(),
      minOrder: m.number(['minOrder']),
      costCoins: m.number(['costCoins', 'cost']).toInt(),
      validUntil: m.date(['validUntil']) ?? DateTime.now(),
      state: state,
      applicableOn: applicable.isEmpty ? 'All collections' : applicable,
      code: m.strOrNull(['code']),
      redemptionId: m.strOrNull(['redemptionId']),
      qrToken: m.strOrNull(['qrToken', 'token']),
      usedAt: m.date(['usedAt']),
      logoUrl: m.strOrNull(['logoUrl', 'profilePhotoUrl', 'avatarUrl']),
      imageUrl: m.strOrNull(['imageUrl', 'profileBannerUrl', 'bannerUrl']),
      category: m.str(['category']),
    );
  }
}
