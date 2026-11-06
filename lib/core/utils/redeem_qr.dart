import 'dart:math';

/// What the customer's coupon QR holds and how the designer's scanner reads
/// it back.
///
/// The QR carries only a random token (`flaunze://redeem/<token>`), never
/// the customer's name or the discount: the server looks the token up.
/// Staff can also type the redemption ID printed under it
/// ([RedemptionId]) when the camera cannot read the screen.
abstract final class RedeemQr {
  static const _prefix = 'flaunze://redeem/';

  static String encode(String token) => '$_prefix$token';

  /// Whether [raw] came from a Flaunze coupon QR (not typed).
  static bool isQr(String raw) => raw.trim().toLowerCase().startsWith(_prefix);

  /// Token from a scanned QR, or the typed text tidied into a redemption
  /// ID ([RedemptionId.normalize]). Empty when there is nothing to look up.
  static String parse(String raw) {
    final s = raw.trim();
    if (isQr(s)) return s.substring(_prefix.length).trim();
    return RedemptionId.normalize(s);
  }
}

/// A customer's own redemption ID, e.g. `FLZ-M8RT-3VX7`.
///
/// - `FLZ` = Flaunze, then 8 characters from 31 that cannot be mixed up
///   (no 0 / O, 1 / I / L).
/// - 7 are random (31⁷ ≈ 27.5 billion), so IDs cannot be guessed by
///   counting up from your own.
/// - The 8th is a **check character** (weighted sum mod 31): one wrong
///   character, or two neighbours swapped, makes the ID invalid, so a
///   typo is caught on the phone and never opens another customer's
///   coupon.
abstract final class RedemptionId {
  static const prefix = 'FLZ';
  static const alphabet = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
  static const _body = 7;

  /// What staff see as a hint.
  static const example = 'FLZ-M8RT-3VX7';

  /// A new random ID ([random] should be `Random.secure()`).
  static String generate(Random random) => fromBody(
    [for (var i = 0; i < _body; i++) alphabet[random.nextInt(alphabet.length)]]
        .join(),
  );

  /// `FLZ-` + [body] (7 characters from [alphabet]) + its check character.
  static String fromBody(String body) {
    assert(body.length == _body && body.split('').every(alphabet.contains));
    final all = '$body${_check(body)}';
    return '$prefix-${all.substring(0, 4)}-${all.substring(4)}';
  }

  /// Typed text in the standard form: upper case, spaces and dashes put
  /// right ("flz m8rt3vxp" → "FLZ-M8RT-3VX7"). Anything that is not
  /// `FLZ` + 8 characters comes back cleaned but unformatted.
  static String normalize(String input) {
    final s = input.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
    if (s.length != prefix.length + _body + 1 || !s.startsWith(prefix)) {
      return s;
    }
    final rest = s.substring(prefix.length);
    return '$prefix-${rest.substring(0, 4)}-${rest.substring(4)}';
  }

  /// Well formed and the check character matches.
  static bool isValid(String id) {
    final n = normalize(id);
    if (!RegExp('^$prefix-[$alphabet]{4}-[$alphabet]{4}\$').hasMatch(n)) {
      return false;
    }
    final chars = n.substring(prefix.length).replaceAll('-', '');
    return _check(chars.substring(0, _body)) == chars[_body];
  }

  /// Check character: makes `Σ position × value` (positions 1–8)
  /// divisible by 31. As 31 is prime, every single wrong character and
  /// every swap of two neighbours breaks that sum.
  static String _check(String body) {
    var sum = 0;
    for (var i = 0; i < body.length; i++) {
      sum += (i + 1) * alphabet.indexOf(body[i]);
    }
    // 4 × 8 = 32 ≡ 1 (mod 31), so 4 undoes the weight of position 8.
    return alphabet[(-4 * sum) % alphabet.length];
  }
}
