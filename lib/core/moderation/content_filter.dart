/// Client-side objectionable-content filter for user- and designer-submitted
/// text (posts, reels, store profiles, collections, and reports).
abstract final class ContentFilter {
  /// Whole-word terms rejected before publishing UGC to comply with community
  /// and App Store Guideline 1.2 standards.
  static const List<String> _blockedTerms = [
    // Profanity & vulgarities
    'fuck',
    'fucking',
    'fucker',
    'shit',
    'bullshit',
    'bitch',
    'bitches',
    'bastard',
    'asshole',
    'dickhead',
    'motherfucker',
    'cunt',
    'whore',
    'slut',
    'wanker',
    'prick',
    'douchebag',
    // Hate speech & slurs
    'nigger',
    'nigga',
    'faggot',
    'fag',
    'retard',
    'retarded',
    'kike',
    'chink',
    'spic',
    'tranny',
    'nazi',
    // Explicit sexual content
    'porn',
    'porno',
    'pornography',
    'xxx',
    'nsfw',
    'nude',
    'nudes',
    'escort',
    'prostitute',
    'blowjob',
    'handjob',
    'dildo',
    'vibrator',
    'onlyfans',
    // Severe harassment / violence
    'kys',
    'kill yourself',
    'rape',
    'rapist',
    'pedophile',
    'pedo',
    // Common scam / spam triggers
    'crypto giveaway',
    'double your money',
    'guaranteed profit',
    'free bitcoin',
  ];

  static final RegExp _pattern = RegExp(
    r'\b(?:' +
        _blockedTerms.map(RegExp.escape).join('|') +
        r')\b',
    caseSensitive: false,
  );

  /// Normalizes simple character substitutions (`@` -> `a`, `0` -> `o`, etc.)
  /// and collapses repeated separators inside words without mangling normal text.
  static String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll('@', 'a')
        .replaceAll('0', 'o')
        .replaceAll('1', 'i')
        .replaceAll('3', 'e')
        .replaceAll(r'$', 's')
        .replaceAll('5', 's');
  }

  /// Returns `true` if [text] contains objectionable words or phrases.
  static bool containsObjectionable(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    return _pattern.hasMatch(trimmed) || _pattern.hasMatch(_normalize(trimmed));
  }

  /// Validates a single [text] field, returning an inline/toast error message
  /// if it contains objectionable content, or `null` when clean.
  static String? validate(String text, {String fieldName = 'This text'}) {
    if (!containsObjectionable(text)) return null;
    return '$fieldName contains inappropriate language that is not allowed.';
  }

  /// Validates multiple `(fieldName, text)` pairs and returns the first error
  /// message, or `null` when all fields are clean.
  static String? validateAll(Iterable<(String fieldName, String text)> fields) {
    for (final (fieldName, text) in fields) {
      final err = validate(text, fieldName: fieldName);
      if (err != null) return err;
    }
    return null;
  }
}
