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
