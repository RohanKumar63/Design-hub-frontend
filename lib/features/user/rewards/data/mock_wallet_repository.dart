import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../../../core/mock/mock_coupon_offers.dart';
import '../domain/wallet.dart';

/// In-memory wallet that behaves like the server would:
/// - 1 coin per liked post / reel, once per item (like / unlike / like again
///   earns nothing more);
/// - coins are kept per designer and only unlock that designer's coupons,
///   which are the offers the designer created ([MockCouponOffers]);
/// - unlocking spends the coins and returns a code to show at the store.
///
/// Starts with some coins and coupons so the wallet is not empty. State is
/// shared by every instance until [reset] (tests) or the app restarts.
class MockWalletRepository implements WalletRepository {
  const MockWalletRepository({this.simulateError = false});

  final bool simulateError;

  static Map<String, int> _coins = _seedCoins();
  static List<CoinActivity> _activity = _seedActivity();
  static Set<String> _paidContent = {};

  /// Unlocked coupons by id (active or used).
  static Map<String, Coupon> _mine = _seedMine();

  /// Back to the starting state (tests, new sign-in).
  static void reset() {
    _coins = _seedCoins();
    _activity = _seedActivity();
    _paidContent = {};
    _mine = _seedMine();
  }

  /// All coins, for the Profile tile (no extra request).
  static int get totalNow => _coins.values.fold(0, (a, b) => a + b);

  static Map<String, int> _seedCoins() => {
    'aarna-couture': 120,
    'style-by-neha': 80,
    'riwaaz-studio': 30,
    'kavya-designs': 15,
  };

  static List<CoinActivity> _seedActivity() {
    final now = DateTime.now();
    CoinActivity like(String id, bool reel, int hoursAgo) => CoinActivity(
      move: reel ? CoinMove.likeReel : CoinMove.likePost,
      designerId: id,
      designerName: MockBackend.designer(id)?.name ?? id,
      title: reel ? 'Liked a reel' : 'Liked a post',
      coins: 1,
      date: now.subtract(Duration(hours: hoursAgo)),
    );
    return [
      like('aarna-couture', true, 3),
      like('style-by-neha', false, 9),
      like('aarna-couture', false, 26),
      like('riwaaz-studio', true, 50),
      like('kavya-designs', false, 75),
    ];
  }

  static Map<String, Coupon> _seedMine() {
    final a = _fromOffer(MockCouponOffers.byId('aarna-couture-c10')!);
    final n = _fromOffer(MockCouponOffers.byId('style-by-neha-c15')!);
    return {
      a.id: _withState(a, CouponState.active),
      n.id: _withState(n, CouponState.used),
    };
  }

  /// The designer's offer as the customer sees it.
  static Coupon _fromOffer(MockCouponOffer o) {
    final d = MockBackend.designer(o.designerId);
    final store = d?.name ?? o.designerId;
    return Coupon(
      id: o.id,
      designerId: o.designerId,
      designerName: store,
      discountPercent: o.percent,
      minOrder: o.minOrder,
      costCoins: o.cost,
      validUntil: o.validUntil,
      state: CouponState.available,
      applicableOn: o.applicableOn.isEmpty
          ? 'All collections from $store'
          : o.applicableOn,
      code: o.code,
      logoUrl: d?.avatarUrl,
      imageUrl: d?.coverUrl,
      category: d?.categories.take(3).join(', ') ?? '',
    );
  }

  /// [c] in [state]; the code is only shown once unlocked. An unlocked
  /// coupon past its date reads as expired.
  static Coupon _withState(Coupon c, CouponState state) {
    final s =
        state == CouponState.active && c.validUntil.isBefore(DateTime.now())
        ? CouponState.expired
        : state;
    return Coupon(
      id: c.id,
      designerId: c.designerId,
      designerName: c.designerName,
      discountPercent: c.discountPercent,
      minOrder: c.minOrder,
      costCoins: c.costCoins,
      validUntil: c.validUntil,
      state: s,
      applicableOn: c.applicableOn,
      code: s == CouponState.available ? null : c.code,
      logoUrl: c.logoUrl,
      imageUrl: c.imageUrl,
      category: c.category,
    );
  }

  Future<void> _guard([int ms = 250]) async {
    await fakeDelay(ms);
    if (simulateError) throw Exception('Mock error');
  }

  static DesignerCoins _coinsFor(String id) {
    final d = MockBackend.designer(id);
    return DesignerCoins(
      designerId: id,
      designerName: d?.name ?? id,
      coins: _coins[id] ?? 0,
      logoUrl: d?.avatarUrl,
      coverUrl: d?.bannerUrl,
      category: d?.categories.take(3).join(', ') ?? '',
    );
  }

  @override
  Future<WalletSummary> loadWallet() async {
    await _guard();
    final designers = [
      for (final e in _coins.entries)
        if (e.value > 0) _coinsFor(e.key),
    ]..sort((a, b) => b.coins.compareTo(a.coins));
    return WalletSummary(
      totalCoins: totalNow,
      byDesigner: designers,
      activity: [..._activity]..sort((a, b) => b.date.compareTo(a.date)),
      activeCoupons: _mine.values
          .where((c) => _withState(c, c.state).state == CouponState.active)
          .length,
    );
  }

  @override
  Future<DesignerWallet> loadDesignerWallet(String designerId) async {
    await _guard();
    final now = DateTime.now();
    return DesignerWallet(
      coins: _coinsFor(designerId),
      // What the designer offers right now, minus what is unlocked.
      coupons: [
        for (final o in MockCouponOffers.of(designerId))
          if (o.liveAt(now) && !_mine.containsKey(o.id))
            _withState(_fromOffer(o), CouponState.available),
      ]..sort((a, b) => a.costCoins.compareTo(b.costCoins)),
      activity: [
        for (final a in _activity)
          if (a.designerId == designerId) a,
      ]..sort((a, b) => b.date.compareTo(a.date)),
    );
  }

  @override
  Future<Coupon> loadCoupon(String couponId) async {
    await _guard(200);
    final mine = _mine[couponId];
    if (mine != null) return _withState(mine, mine.state);
    final offer = MockCouponOffers.byId(couponId);
    if (offer == null || !offer.liveAt(DateTime.now())) {
      throw const CouponException('This coupon is no longer available.');
    }
    return _withState(_fromOffer(offer), CouponState.available);
  }

  @override
  Future<EarnResult> earnForLike({
    required String designerId,
    required String contentId,
    required bool isReel,
  }) async {
    await _guard(150);
    final name = MockBackend.designer(designerId)?.name ?? designerId;
    // Once per post / reel, however often it is liked.
    if (!_paidContent.add(contentId)) {
      return EarnResult(
        earned: 0,
        designerName: name,
        designerCoins: _coins[designerId] ?? 0,
      );
    }
    final balance = (_coins[designerId] ?? 0) + 1;
    _coins[designerId] = balance;
    _activity.add(
      CoinActivity(
        move: isReel ? CoinMove.likeReel : CoinMove.likePost,
        designerId: designerId,
        designerName: name,
        title: isReel ? 'Liked a reel' : 'Liked a post',
        coins: 1,
        date: DateTime.now(),
      ),
    );
    return EarnResult(earned: 1, designerName: name, designerCoins: balance);
  }

  @override
  Future<Coupon> unlockCoupon(String couponId) async {
    await _guard(400);
    if (_mine.containsKey(couponId)) {
      throw const CouponException('You have already unlocked this coupon.');
    }
    // The designer may have paused, changed or removed it meanwhile.
    final offer = MockCouponOffers.byId(couponId);
    if (offer == null || !offer.active) {
      throw const CouponException('This coupon is no longer available.');
    }
    if (offer.expiredAt(DateTime.now())) {
      throw const CouponException('This coupon has expired.');
    }
    final coupon = _fromOffer(offer);
    final have = _coins[coupon.designerId] ?? 0;
    if (have < coupon.costCoins) {
      throw CouponException(
        'You need ${coupon.costCoins - have} more coins from '
        '${coupon.designerName}.',
      );
    }
    _coins[coupon.designerId] = have - coupon.costCoins;
    _activity.add(
      CoinActivity(
        move: CoinMove.unlockCoupon,
        designerId: coupon.designerId,
        designerName: coupon.designerName,
        title: 'Unlocked ${coupon.title}',
        coins: -coupon.costCoins,
        date: DateTime.now(),
      ),
    );
    offer.unlocked++;
    // Keeps the terms it was unlocked with, even if the designer edits it.
    final unlocked = _withState(coupon, CouponState.active);
    _mine[couponId] = unlocked;
    return unlocked;
  }

  @override
  Future<List<Coupon>> loadMyCoupons() async {
    await _guard();
    return [
      for (final c in _mine.values.toList().reversed) _withState(c, c.state),
    ];
  }
}
