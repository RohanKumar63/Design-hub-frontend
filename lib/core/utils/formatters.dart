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

  /// 1.2 → "1.2 km".
  static String distanceShort(double km) => '${km.toStringAsFixed(1)} km';

  /// 4.8, 120 → "4.8 (120 reviews)".
  static String ratingWithReviews(double value, int count) =>
      '${rating(value)} (${reviews(count)})';

  /// 5 → "~ 5 min drive".
  static String driveTime(int minutes) => '~ $minutes min drive';

  /// 1 → "1 Day", 7 → "7 Days".
  static String days(int count) => '$count ${count == 1 ? 'Day' : 'Days'}';

  /// "10:00 AM – 8:00 PM" (opening hours).
  static String hoursRange(DateTime open, DateTime close) {
    final f = DateFormat('h:mm a');
    return '${f.format(open)} – ${f.format(close)}';
  }

  /// "Sat, 28 Sep 2025"
  static String date(DateTime value) =>
      DateFormat('EEE, dd MMM yyyy').format(value);

  /// "11:00 AM - 12:00 PM"
  static String timeRange(DateTime start, DateTime end) {
    final f = DateFormat('hh:mm a');
    return '${f.format(start)} - ${f.format(end)}';
  }

  /// "22 Sep 2025"
  static String dateMedium(DateTime value) =>
      DateFormat('d MMM yyyy').format(value);

  /// "22 Sep 2025 (Mon)"; [longWeekday] gives "22 Sep 2025 (Monday)".
  static String dateWithWeekday(DateTime value, {bool longWeekday = false}) =>
      '${dateMedium(value)} (${DateFormat(longWeekday ? 'EEEE' : 'EEE').format(value)})';

  /// "11:00 AM", "01:30 PM"
  static String time(DateTime value) => DateFormat('hh:mm a').format(value);

  /// Minutes after midnight → "10:00 PM" (quiet hours, opening times).
  static String minutesOfDay(int minutes) =>
      time(DateTime(2000, 1, 1, minutes ~/ 60 % 24, minutes % 60));

  /// "2:00 PM - 3:00 PM" (no leading zero).
  static String timeRangeShort(DateTime start, DateTime end) {
    final f = DateFormat('h:mm a');
    return '${f.format(start)} - ${f.format(end)}';
  }

  /// 60 min → "1 hour", 90 → "1 hr 30 min", 45 → "45 min", 120 → "2 hours".
  static String duration(Duration value) {
    final h = value.inHours;
    final m = value.inMinutes % 60;
    if (h == 0) return '$m min';
    if (m == 0) return '$h ${h == 1 ? 'hour' : 'hours'}';
    return '$h hr $m min';
  }

  /// "11:00 AM - 12:00 PM (1 hour)"
  static String timeRangeWithDuration(DateTime start, DateTime end) =>
      '${timeRange(start, end)} (${duration(end.difference(start))})';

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
