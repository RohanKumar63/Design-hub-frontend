import 'package:intl/intl.dart';

/// Display formatting for backend values. Screens never build these strings
/// by hand, so every number/date shown in the UI stays dynamic.
abstract final class Formatters {
  /// 12400 → "12.4K", 1500000 → "1.5M", 950 → "950".
  static String compactCount(int value) =>
      NumberFormat.compact(locale: 'en').format(value);

  /// 4.8 → "4.8".
  static String rating(double value) => value.toStringAsFixed(1);

  /// 1 → "1 review", 128 → "128 reviews".
  static String reviews(int count) =>
      '$count ${count == 1 ? 'review' : 'reviews'}';

  /// 2.4 → "2.4 km away".
  static String distance(double km) => '${km.toStringAsFixed(1)} km away';

  /// "Sat, 28 Sep 2025"
  static String date(DateTime value) =>
      DateFormat('EEE, dd MMM yyyy').format(value);

  /// "11:00 AM - 12:00 PM"
  static String timeRange(DateTime start, DateTime end) {
    final f = DateFormat('hh:mm a');
    return '${f.format(start)} - ${f.format(end)}';
  }

  /// ₹1,250 (no decimals when the amount is whole).
  static String rupees(num amount) => NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: amount % 1 == 0 ? 0 : 2,
  ).format(amount);

  /// Section titles with a live count: "Upcoming Bookings (2)".
  static String titleWithCount(String title, int count) => '$title ($count)';

  /// 0 → "No saved items", 1 → "1 saved item", 5 → "5 saved items".
  static String countOrEmpty(
    int count, {
    required String empty,
    required String singular,
    required String plural,
  }) => switch (count) {
    0 => empty,
    1 => '1 $singular',
    _ => '$count $plural',
  };
}
