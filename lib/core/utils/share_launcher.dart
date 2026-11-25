import 'dart:ui';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the phone's share sheet. Behind an interface so screens can be
/// tested without the platform plugin.
abstract interface class ShareLauncher {
  /// Shares [text] (with an optional link) through any app.
  Future<bool> shareText(String text, {String? subject});

  /// Shares the picture at [url] as a file, so the viewer can send it or
  /// pick "Save image" to keep it on the phone.
  Future<bool> shareImage(String url, {String? text});
}

class PlatformShareLauncher implements ShareLauncher {
  const PlatformShareLauncher();

  // iOS/iPadOS requires a non-zero popover origin when sharing from an iPad
  // (including iPhone apps running in iPad compatibility mode during review).
  static const Rect _fallbackOrigin = Rect.fromLTWH(0, 0, 10, 10);

  @override
  Future<bool> shareText(String text, {String? subject}) async {
    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: subject,
          sharePositionOrigin: _fallbackOrigin,
        ),
      );
      return result.status != ShareResultStatus.unavailable;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> shareImage(String url, {String? text}) async {
    try {
      final file = await DefaultCacheManager().getSingleFile(url);
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: text,
          sharePositionOrigin: _fallbackOrigin,
        ),
      );
      return result.status != ShareResultStatus.unavailable;
    } catch (_) {
      return false;
    }
  }
}

/// Public web links the share sheet sends (the website opens the app when
/// it is installed). `TODO(backend)`: real domain and deep links.
abstract final class ShareLinks {
  static const String _base = 'https://flaunze.app';

  static String store(String designerId) => '$_base/store/$designerId';
  static String post(String postId) => '$_base/post/$postId';
  static String reel(String reelId) => '$_base/reel/$reelId';
}
