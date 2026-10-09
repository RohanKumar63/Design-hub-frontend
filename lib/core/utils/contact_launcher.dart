import 'package:url_launcher/url_launcher.dart';

/// Opens the phone dialer / mail app. Behind an interface so screens can be
/// tested without the platform plugin.
abstract interface class ContactLauncher {
  /// Returns false when no app could handle it.
  Future<bool> call(String phone);

  Future<bool> email(String address, {String? subject});
}

class UrlContactLauncher implements ContactLauncher {
  const UrlContactLauncher();

  @override
  Future<bool> call(String phone) async {
    // Keep only what a dialer understands: "+91 1800 123 4567" → "+9118001234567".
    final digits = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (digits.isEmpty) return false;
    return _open(Uri(scheme: 'tel', path: digits));
  }

  @override
  Future<bool> email(String address, {String? subject}) {
    if (address.trim().isEmpty) return Future.value(false);
    return _open(
      Uri(
        scheme: 'mailto',
        path: address.trim(),
        query: subject == null
            ? null
            : 'subject=${Uri.encodeComponent(subject)}',
      ),
    );
  }

  Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri);
    } catch (_) {
      return false;
    }
  }
}
