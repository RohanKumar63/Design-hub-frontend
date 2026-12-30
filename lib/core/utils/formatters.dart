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

  /// 1 → "1 result", 24 → "24 results".
  static String results(int count) =>
      '$count ${count == 1 ? 'result' : 'results'}';

  /// 2.4 → "2.4 km away".
  static String distance(double km) => '${distanceShort(km)} away';

  /// 1.2 → "1.2 km", 1742.6 → "1,743 km" (no decimals once it is far).
  static String distanceShort(double km) => km < 100
      ? '${km.toStringAsFixed(1)} km'
      : '${NumberFormat.decimalPattern('en_IN').format(km.round())} km';

  /// 4.8, 120 → "4.8 (120 reviews)".
  static String ratingWithReviews(double value, int count) =>
      '${rating(value)} (${reviews(count)})';

  /// 5 → "~ 5 min drive", 95 → "~ 1 hr 35 min drive", 600 → "~ 10 hr drive".
  static String driveTime(int minutes) {
    if (minutes < 60) return '~ $minutes min drive';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    return rest == 0 || hours >= 5
        ? '~ $hours hr drive'
        : '~ $hours hr $rest min drive';
  }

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

  /// "Sep 22, 2025" (post / reel dates).
  static String dateShortUs(DateTime value) =>
      DateFormat('MMM dd, yyyy').format(value);

  /// Video length: 28 s → "0:28", 75 s → "1:15".
  static String clock(Duration value) {
    final s = value.inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  /// "12 March 2001"
  static String dateFull(DateTime value) =>
      DateFormat('d MMMM yyyy').format(value);

  /// "22 Sep"
  static String dayMonth(DateTime value) => DateFormat('d MMM').format(value);

  /// "Tuesday, 22 Sep"
  static String weekdayDayMonth(DateTime value) =>
      DateFormat('EEEE, d MMM').format(value);

  /// Whole hours: 4 → "4 hrs", 1 → "1 hr"; otherwise "1 hr 30 min".
  static String hoursShort(Duration value) {
    final h = value.inHours;
    final m = value.inMinutes % 60;
    final hours = '$h ${h == 1 ? 'hr' : 'hrs'}';
    if (h == 0) return '$m min';
    return m == 0 ? hours : '$hours $m min';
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

  /// "Wed" (weekday strip).
  static String weekdayShort(DateTime value) => DateFormat('EEE').format(value);

  /// "September 2025"
  static String monthYear(DateTime value) =>
      DateFormat('MMMM yyyy').format(value);

  /// "Wednesday, 24 September 2025"
  static String dateLong(DateTime value) =>
      DateFormat('EEEE, d MMMM yyyy').format(value);

  /// Slot chip: "10:00 - 11:30 AM", or "11:00 AM - 12:30 PM" across noon.
  /// [start]/[end] are offsets from midnight.
  static String slotRange(Duration start, Duration end) {
    final day = DateTime(2000);
    final s = day.add(start);
    final e = day.add(end);
    final sameHalf = (s.hour < 12) == (e.hour < 12);
    final startText = DateFormat(sameHalf ? 'h:mm' : 'h:mm a').format(s);
    return '$startText - ${DateFormat('h:mm a').format(e)}';
  }

  /// Confirmation row: "12:00 PM – 01:00 PM".
  static String slotRangeLong(Duration start, Duration end) {
    final day = DateTime(2000);
    final f = DateFormat('hh:mm a');
    return '${f.format(day.add(start))} – ${f.format(day.add(end))}';
  }

  static final _isoTimestampPattern = RegExp(
    r'\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:?\d{2})',
  );

  /// Replaces raw ISO-8601 UTC/offset timestamps embedded in backend text
  /// with the device's local date and time (e.g. "31 Dec 2026, 12:47 AM").
  static String localizeIsoDatesInText(String text) {
    if (!text.contains('T')) return text;
    return text.replaceAllMapped(_isoTimestampPattern, (m) {
      final parsed = DateTime.tryParse(m.group(0)!);
      if (parsed == null) return m.group(0)!;
      return DateFormat('d MMM yyyy, h:mm a').format(parsed.toLocal());
    });
  }

  /// Notification time: "2 min ago" / "1 hour ago" today,
  /// "Yesterday, 6:30 PM", then "20 Sep 2025". [now] for tests.
  static String notificationTime(DateTime time, {DateTime? now}) {
    final local = time.toLocal();
    final n = (now ?? DateTime.now()).toLocal();
    final today = DateTime(n.year, n.month, n.day);
    final day = DateTime(local.year, local.month, local.day);
    final days = today.difference(day).inDays;
    if (days <= 0) {
      final diff = n.difference(local);
      if (diff.inMinutes < 1) return 'just now';
      if (diff.inHours < 1) return '${diff.inMinutes} min ago';
      final h = diff.inHours;
      return '$h ${h == 1 ? 'hour' : 'hours'} ago';
    }
    if (days == 1) return 'Yesterday, ${DateFormat('h:mm a').format(local)}';
    return dateMedium(local);
  }

  /// "just now", "5 minutes ago", "2 hours ago", "3 days ago"; older posts
  /// fall back to "12 Sep 2025". [now] is injectable for tests.
  static String timeAgo(DateTime time, {DateTime? now}) {
    final local = time.toLocal();
    final n = (now ?? DateTime.now()).toLocal();
    final diff = n.difference(local);
    String unit(int n, String word) => '$n $word${n == 1 ? '' : 's'} ago';
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return unit(diff.inMinutes, 'minute');
    if (diff.inDays < 1) return unit(diff.inHours, 'hour');
    if (diff.inDays < 7) return unit(diff.inDays, 'day');
    return DateFormat('d MMM yyyy').format(local);
  }

  /// ₹1,250 (no decimals when the amount is whole).
  /// Service price range: 15000, 25000 → "₹15,000 – ₹25,000". No [max]
  /// (or not above [min]) → a single price "₹15,000". [compact] shortens
  /// for narrow cards: "₹15K – ₹25K".
  static String priceRange(num min, num? max, {bool compact = false}) {
    String f(num v) => compact ? compactRupees(v) : rupees(v);
    if (max == null || max <= min) return f(min);
    return '${f(min)} – ${f(max)}';
  }

  /// 15000 → "₹15K", 4500 → "₹4.5K", 900 → "₹900".
  static String compactRupees(num amount) =>
      '₹${NumberFormat.compact(locale: 'en').format(amount)}';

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
