import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../app/theme/app_colors.dart';
import '../config/api_config.dart';
import '../media/memory_images.dart';
import '../network/network_status.dart';
import '../session/session.dart';
import '../content/app_banners.dart';

/// Single widget for every picture that can come from the backend.
///
/// [source] is whatever the data layer provides:
/// - `https://…` / `http://…` → downloaded and cached on disk,
/// - `/uploads/…` (no host)    → prefixed with `ApiConfig.mediaBaseUrl`,
/// - `/api/…` (no host)        → the Flaunze API ([ApiConfig.baseUrl]);
///   sent with the login token, which the API needs for every picture,
/// - `assets/…`                → bundled file (mock data, brand fallbacks),
/// - `null` / empty / garbage  → [fallbackAsset] if given, else a neutral tile.
///
/// It never throws and never shows a broken image: while loading it shows a
/// soft placeholder, and on any failure it shows the fallback. Screens just
/// pass `model.imageUrl` and do not decide anything themselves.
class AppImage extends StatelessWidget {
  const AppImage(
    this.source, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.semanticLabel,
    this.fallbackAsset,
    this.fallback,
  });

  final String? source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;
  final String? semanticLabel;

  /// Bundled image shown when [source] is missing or fails to load.
  final String? fallbackAsset;

  /// Custom widget shown when [source] is missing or fails to load. Takes
  /// precedence over [fallbackAsset] and the default placeholder tile.
  final Widget? fallback;

  /// Turns a backend value into something loadable, or `null` if unusable.
  /// Also used for reel videos (`/api/...` paths → absolute URLs).
  static String? resolve(String? raw) {
    final s = raw?.trim();
    if (s == null || s.isEmpty || s == 'null') return null;
    if (s.startsWith('assets/')) return s;
    if (s.startsWith(MemoryImages.scheme)) {
      return MemoryImages.get(s) == null ? null : s;
    }
    if (s.startsWith('http://') || s.startsWith('https://')) {
      return (Uri.tryParse(s)?.host ?? '').isNotEmpty ? s : null;
    }
    if (s.startsWith('/api/') && ApiConfig.baseUrl.isNotEmpty) {
      return '${_noSlash(ApiConfig.baseUrl)}$s';
    }
    if (s.startsWith('/') && ApiConfig.mediaBaseUrl.isNotEmpty) {
      final base = ApiConfig.mediaBaseUrl.endsWith('/')
          ? ApiConfig.mediaBaseUrl.substring(
              0,
              ApiConfig.mediaBaseUrl.length - 1,
            )
          : ApiConfig.mediaBaseUrl;
      return '$base$s';
    }
    return null;
  }

  static String _noSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;

  /// Optional override for tests so widget tests avoid initializing sqflite.
  static BaseCacheManager? cacheManagerOverride;

  /// Pictures from the Flaunze API need the login token (and the ngrok
  /// header); other hosts get no headers.
  static Map<String, String>? headersFor(String url) {
    final api = ApiConfig.baseUrl;
    if (api.isEmpty || !url.startsWith(_noSlash(api))) return null;
    return {
      if (api.contains('ngrok')) 'ngrok-skip-browser-warning': 'true',
      if (Session.accessToken case final t?) 'Authorization': 'Bearer $t',
    };
  }

  @override
  Widget build(BuildContext context) {
    final src = resolve(source);
    final Widget image;
    if (src == null) {
      image = _fallback();
    } else if (src.startsWith('assets/')) {
      image = _asset(src, onError: _tile);
    } else if (src.startsWith(MemoryImages.scheme)) {
      image = Image.memory(
        MemoryImages.get(src)!,
        width: width,
        height: height,
        fit: fit,
        alignment: alignment,
        errorBuilder: (_, _, _) => _fallback(),
      );
    } else {
      // Decode at display size to keep memory low for large uploads.
      final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2;
      final cacheW = (width != null && width!.isFinite)
          ? (width! * dpr).round()
          : null;
      // Rebuilt with a new key when the phone comes back online, so a
      // photo that failed offline loads by itself. Offline failures show
      // the soft placeholder, not a "broken image" icon.
      final network = NetworkStatus.instance;
      image = ListenableBuilder(
        listenable: network,
        builder: (context, _) => CachedNetworkImage(
          key: ValueKey('$src#${network.generation}'),
          cacheManager: cacheManagerOverride,
          imageUrl: src,
          httpHeaders: headersFor(src),
          width: width,
          height: height,
          fit: fit,
          alignment: alignment,
          memCacheWidth: cacheW,
          fadeInDuration: const Duration(milliseconds: 150),
          placeholder: (_, _) => _placeholder(),
          errorWidget: (_, _, _) =>
              network.isOnline ? _fallback() : _placeholder(),
        ),
      );
    }
    return Semantics(image: true, label: semanticLabel, child: image);
  }

  Widget _asset(String path, {required Widget Function() onError}) =>
      Image.asset(
        path,
        width: width,
        height: height,
        fit: fit,
        alignment: alignment,
        errorBuilder: (_, _, _) => onError(),
      );

  Widget _fallback() =>
      fallback ??
      (fallbackAsset == null ? _tile() : _asset(fallbackAsset!, onError: _tile));

  Widget _placeholder() => Container(
    width: width,
    height: height,
    color: AppColors.imagePlaceholder,
  );

  Widget _tile() => Container(
    width: width,
    height: height,
    color: AppColors.imagePlaceholder,
    alignment: Alignment.center,
    child: const Icon(
      Icons.image_not_supported_outlined,
      size: 20,
      color: AppColors.textHint,
    ),
  );
}

/// A fixed banner that the backend may override (see [BannerSlot]).
/// Shows the backend image when one is set, otherwise the bundled default.
class BannerImage extends StatelessWidget {
  const BannerImage(
    this.slot, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });

  final BannerSlot slot;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => AppImage(
    AppBanners.urlFor(slot) ?? slot.defaultSource,
    width: width,
    height: height,
    fit: fit,
    alignment: alignment,
    fallbackAsset: slot.fallbackAsset,
  );
}

/// Image provider for a [BannerSlot], for places that need an
/// `ImageProvider` (e.g. `DecorationImage`). Backend URL when set, otherwise
/// the slot's default (CDN photo or bundled asset).
ImageProvider bannerImageProvider(BannerSlot slot) {
  final src =
      AppImage.resolve(AppBanners.urlFor(slot)) ??
      AppImage.resolve(slot.defaultSource);
  if (src != null && !src.startsWith('assets/')) {
    return CachedNetworkImageProvider(src, headers: AppImage.headersFor(src));
  }
  return AssetImage(src ?? slot.defaultSource);
}
