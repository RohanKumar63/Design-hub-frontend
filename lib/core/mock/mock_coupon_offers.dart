import 'dart:math';

import '../utils/redeem_qr.dart';
import 'mock_backend.dart';

/// One coupon a designer offers for coins (the "server" row).
class MockCouponOffer {
  MockCouponOffer({
    required this.id,
    required this.designerId,
    required this.code,
    required this.percent,
    required this.minOrder,
    required this.cost,
    required this.validUntil,
    this.applicableOn = '',
    this.active = true,
    this.unlocked = 0,
    this.redeemed = 0,
  });

  final String id;
  final String designerId;

  /// Shown to the store when a customer redeems it, e.g. "AARNA20".
  final String code;
  final int percent;
  final num minOrder;
  final int cost;
  final DateTime validUntil;

  /// Empty = all collections.
  final String applicableOn;

  /// Paused offers are hidden from customers.
  final bool active;

  /// Customers who unlocked / redeemed it so far.
  int unlocked;
  int redeemed;

  bool expiredAt(DateTime now) => !validUntil.isAfter(now);

  /// Customers can unlock it right now.
  bool liveAt(DateTime now) => active && !expiredAt(now);
}

/// One customer's unlocked coupon (the "server" row behind the QR).
///
/// Every customer who unlocks an offer sees the same [code] (e.g.
/// "AARNA20"), but gets their own random [id] ("FLZ-M8RT-3VX7",
/// [RedemptionId]) and secret [token] for
/// the QR, so redeeming one customer's coupon never touches another's.
/// The terms are copied at unlock, so later edits to the offer do not
/// change it.
class MockRedemption {
  MockRedemption({
    required this.id,
    required this.token,
    required this.offerId,
    required this.designerId,
    required this.customerId,
    required this.customerName,
    required this.code,
    required this.percent,
    required this.minOrder,
    required this.validUntil,
    required this.applicableOn,
    required this.unlockedAt,
    this.usedAt,
    this.billAmount,
  });

  final String id;
  final String token;
  final String offerId;
  final String designerId;
  final String customerId;
  final String customerName;
  final String code;
  final int percent;
  final num minOrder;
  final DateTime validUntil;
  final String applicableOn;
  final DateTime unlockedAt;

  /// Set when the store redeems it.
  DateTime? usedAt;
  num? billAmount;

  bool get used => usedAt != null;
}

/// Every designer's coupon offers, shared by the designer's Store Coupons
/// page (create / edit / pause) and the customer wallet (unlock), so a
/// coupon a designer creates shows up for customers straight away.
///
/// Each designer starts with three offers (ids `<designerId>-c10/c15/c20`).
abstract final class MockCouponOffers {
  static Map<String, List<MockCouponOffer>> _rows = _seed();
  static int _nextId = 1;
  static List<MockRedemption> _redemptions = _seedRedemptions();

  /// The customer using the mock app (there is one).
  static const me = 'me';

  /// Back to the starting offers (tests).
  static void reset() {
    _rows = _seed();
    _nextId = 1;
    _redemptions = _seedRedemptions();
  }

  static Map<String, List<MockCouponOffer>> _seed() {
    final now = DateTime.now();
    DateTime inDays(int d) => DateTime(now.year, now.month, now.day + d);
    return {
      for (final d in MockBackend.designers)
        d.id: [
          for (final t in const [
            (percent: 10, minOrder: 2999, cost: 50, days: 30, used: (18, 7)),
            (percent: 15, minOrder: 4999, cost: 80, days: 45, used: (11, 4)),
            (percent: 20, minOrder: 7999, cost: 120, days: 60, used: (6, 2)),
          ])
            MockCouponOffer(
              id: '${d.id}-c${t.percent}',
              designerId: d.id,
              code: '${codeWord(d.name)}${t.percent}',
              percent: t.percent,
              minOrder: t.minOrder,
              cost: t.cost,
              validUntil: inDays(t.days),
              unlocked: t.used.$1,
              redeemed: t.used.$2,
            ),
        ],
    };
  }

  /// "Aarna Couture" → "AARNA".
  static String codeWord(String storeName) => storeName
      .trim()
      .split(RegExp(r'\s+'))
      .first
      .toUpperCase()
      .replaceAll(RegExp('[^A-Z]'), '');

  /// A code no other offer of this designer uses: "AARNA20", then
  /// "AARNA20B", "AARNA20C"…
  static String uniqueCode(String designerId, int percent, {String? except}) {
    final name = MockBackend.designer(designerId)?.name ?? designerId;
    final base = '${codeWord(name)}$percent';
    final taken = {
      for (final o in of(designerId))
        if (o.id != except) o.code,
    };
    if (!taken.contains(base)) return base;
    for (var c = 'B'.codeUnitAt(0); ; c++) {
      final code = '$base${String.fromCharCode(c)}';
      if (!taken.contains(code)) return code;
    }
  }

  /// That designer's offers, oldest first.
  static List<MockCouponOffer> of(String designerId) =>
      _rows.putIfAbsent(designerId, () => []);

  static MockCouponOffer? byId(String id) {
    for (final list in _rows.values) {
      for (final o in list) {
        if (o.id == id) return o;
      }
    }
    return null;
  }

  static String newId(String designerId) => '$designerId-coupon-${_nextId++}';

  static void add(MockCouponOffer offer) => of(offer.designerId).add(offer);

  static void replace(MockCouponOffer offer) {
    final list = of(offer.designerId);
    final i = list.indexWhere((o) => o.id == offer.id);
    if (i >= 0) list[i] = offer;
  }

  static void remove(String id) {
    for (final list in _rows.values) {
      list.removeWhere((o) => o.id == id);
    }
  }

  // ---- Unlocked coupons (redemptions) ----

  static final _random = Random.secure();

  /// A secret for the QR: 20 random letters / digits, hard to guess.
  static String _token() {
    const chars = 'abcdefghjkmnpqrstuvwxyz23456789';
    return [for (var i = 0; i < 20; i++) chars[_random.nextInt(chars.length)]]
        .join();
  }

  static MockRedemption _redemptionFor(
    MockCouponOffer o, {
    required String id,
    required String customerId,
    required String customerName,
    required DateTime unlockedAt,
  }) {
    final store = MockBackend.designer(o.designerId)?.name ?? o.designerId;
    return MockRedemption(
      id: id,
      token: _token(),
      offerId: o.id,
      designerId: o.designerId,
      customerId: customerId,
      customerName: customerName,
      code: o.code,
      percent: o.percent,
      minOrder: o.minOrder,
      validUntil: o.validUntil,
      applicableOn: o.applicableOn.isEmpty
          ? 'All collections from $store'
          : o.applicableOn,
      unlockedAt: unlockedAt,
    );
  }

  /// Seeded redemption IDs (fixed so they can be typed when testing).
  /// [me]: Aarna 10 % active, Style by Neha 15 % used. Other customers of
  /// Aarna Couture: Priya 20 % ready to redeem, Ananya and Meera used.
  static final seedMine = RedemptionId.fromBody('K7QMX4P');
  static final seedMineUsed = RedemptionId.fromBody('R9TB2HC');
  static final seedPriya = RedemptionId.fromBody('H4WN8ZE');
  static final seedAnanya = RedemptionId.fromBody('P3DV6KS');
  static final seedMeera = RedemptionId.fromBody('B8XJ5GT');

  static List<MockRedemption> _seedRedemptions() {
    if (!MockBackend.sampleData) return [];
    final now = DateTime.now();
    MockRedemption row(
      String rdm,
      String offerId,
      String customerId,
      String name, {
      required int unlockedDaysAgo,
      int? usedDaysAgo,
      num? bill,
    }) {
      final r = _redemptionFor(
        byId(offerId)!,
        id: rdm,
        customerId: customerId,
        customerName: name,
        unlockedAt: now.subtract(Duration(days: unlockedDaysAgo)),
      );
      if (usedDaysAgo != null) {
        r
          ..usedAt = now.subtract(Duration(days: usedDaysAgo, hours: 2))
          ..billAmount = bill;
      }
      return r;
    }

    return [
      row(seedMine, 'aarna-couture-c10', me, 'You', unlockedDaysAgo: 2),
      row(
        seedMineUsed,
        'style-by-neha-c15',
        me,
        'You',
        unlockedDaysAgo: 9,
        usedDaysAgo: 4,
        bill: 6200,
      ),
      row(
        seedPriya,
        'aarna-couture-c20',
        'priya',
        'Priya Sharma',
        unlockedDaysAgo: 1,
      ),
      row(
        seedAnanya,
        'aarna-couture-c15',
        'ananya',
        'Ananya Iyer',
        unlockedDaysAgo: 6,
        usedDaysAgo: 2,
        bill: 5400,
      ),
      row(
        seedMeera,
        'aarna-couture-c10',
        'meera',
        'Meera Kapoor',
        unlockedDaysAgo: 3,
        usedDaysAgo: 1,
        bill: 3500,
      ),
    ];
  }

  /// That customer's unlocked coupons, oldest first.
  static List<MockRedemption> redemptionsOf(String customerId) => [
    for (final r in _redemptions)
      if (r.customerId == customerId) r,
  ];

  /// That designer's redeemed coupons, latest first.
  static List<MockRedemption> redeemedAt(String designerId) => [
    for (final r in _redemptions)
      if (r.designerId == designerId && r.used) r,
  ]..sort((a, b) => b.usedAt!.compareTo(a.usedAt!));

  /// [customerId]'s unlock of [offerId], if any.
  static MockRedemption? unlockOf(String customerId, String offerId) {
    for (final r in _redemptions) {
      if (r.customerId == customerId && r.offerId == offerId) return r;
    }
    return null;
  }

  /// Unlocks [o] for the customer with a new redemption ID and QR token.
  static MockRedemption unlock(
    MockCouponOffer o, {
    required String customerId,
    required String customerName,
  }) {
    String id;
    do {
      id = RedemptionId.generate(_random);
    } while (findRedemption(id) != null);
    final r = _redemptionFor(
      o,
      id: id,
      customerId: customerId,
      customerName: customerName,
      unlockedAt: DateTime.now(),
    );
    _redemptions.add(r);
    o.unlocked++;
    return r;
  }

  /// By redemption ID ("FLZ-M8RT-3VX7", any spacing / case) or QR token.
  static MockRedemption? findRedemption(String key) {
    final k = RedemptionId.normalize(key).toLowerCase();
    final t = key.trim();
    if (k.isEmpty) return null;
    for (final r in _redemptions) {
      if (r.id.toLowerCase() == k || r.token == t) return r;
    }
    return null;
  }
}
