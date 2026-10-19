import 'package:url_launcher/url_launcher.dart';

/// Opens a web link (a designer's Instagram, website…) in its app or the
/// browser. Behind an interface so screens can be tested without the
/// platform plugin.
abstract interface class LinkLauncher {
  /// Returns false when the link is not valid or no app could open it.
  Future<bool> open(String url);
}

class ExternalLinkLauncher implements LinkLauncher {
  const ExternalLinkLauncher();

  @override
  Future<bool> open(String url) async {
    final text = url.trim();
    if (text.isEmpty) return false;
    final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
    if (uri == null || uri.host.isEmpty) return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
