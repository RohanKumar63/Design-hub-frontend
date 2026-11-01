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

/// Every designer's coupon offers, shared by the designer's Store Coupons
/// page (create / edit / pause) and the customer wallet (unlock), so a
/// coupon a designer creates shows up for customers straight away.
///
/// Each designer starts with three offers (ids `<designerId>-c10/c15/c20`).
abstract final class MockCouponOffers {
  static Map<String, List<MockCouponOffer>> _rows = _seed();
  static int _nextId = 1;

  /// Back to the starting offers (tests).
  static void reset() {
    _rows = _seed();
    _nextId = 1;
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
}
