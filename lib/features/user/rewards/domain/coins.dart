/// What earns coins. The app picks the icon; the backend sends the kind.
enum CoinActivity { signup, booking, review, referral, profile, other }

/// One "How to earn" row.
class CoinWay {
  const CoinWay({
    required this.activity,
    required this.title,
    required this.detail,
    required this.coins,
    this.done = false,
  });

  final CoinActivity activity;
  final String title;
  final String detail;

  /// Coins this earns (each time, unless [done] for one-off rewards).
  final int coins;

  /// A one-off reward that is already collected.
  final bool done;
}

/// One line of the coin history. Negative [coins] = spent.
class CoinEntry {
  const CoinEntry({
    required this.activity,
    required this.title,
    required this.coins,
    required this.date,
  });

  final CoinActivity activity;
  final String title;
  final int coins;
  final DateTime date;
}

/// Everything the Coins page shows; all values come from the backend.
class CoinSummary {
  const CoinSummary({
    required this.balance,
    required this.ways,
    required this.history,
  });

  final int balance;
  final List<CoinWay> ways;

  /// Newest first.
  final List<CoinEntry> history;

  /// Coins earned in [history] during the current calendar month.
  int earnedThisMonth(DateTime now) => history
      .where(
        (e) =>
            e.coins > 0 && e.date.year == now.year && e.date.month == now.month,
      )
      .fold(0, (sum, e) => sum + e.coins);
}

/// The customer's reward coins. The mock is swapped for the real API
/// without touching the screens.
abstract interface class RewardsRepository {
  Future<CoinSummary> loadCoins();
}
