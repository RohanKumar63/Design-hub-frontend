/// A person's name as the server stored it, cleaned for showing: `''`
/// when it is missing or is just their email address (an account whose
/// sign-up details were skipped can come back with the email as its name).
String realName(String? name, String? email) {
  final n = (name ?? '').trim();
  if (n.isEmpty) return '';
  final e = (email ?? '').trim().toLowerCase();
  if (n.toLowerCase() == e) return '';
  // "rohan@gmail.com"-like names are addresses, never names.
  if (RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(n)) return '';
  return n;
}

extension IfEmpty on String {
  /// This text, or [other] when it is empty.
  String ifEmpty(String other) => isEmpty ? other : this;
}

/// Longest name a person can type (field limit and save check).
const maxNameLength = 50;

/// English letters (A–Z), with spaces, dots, apostrophes and hyphens
/// between them. Leaves out other scripts (e.g. Hindi), digits, symbols,
/// `@` (emails), `<>` markup and invisible / right-to-left characters.
final _namePattern = RegExp(r"^[A-Za-z][A-Za-z .'’\-]*$");

/// Why [name] cannot be a person's name, or `null` when it is fine.
/// Empty is the caller's call (required on Edit Profile, optional at setup).
String? nameProblem(String name) {
  final n = name.trim();
  if (n.isEmpty) return 'Enter your full name';
  if (n.length > maxNameLength) {
    return 'Use at most $maxNameLength characters';
  }
  if (!_namePattern.hasMatch(n)) {
    return 'Use English letters only (spaces, . \' - allowed)';
  }
  final letters = RegExp('[A-Za-z]').allMatches(n).length;
  if (letters < 2) return 'Enter your full name';
  return null;
}
