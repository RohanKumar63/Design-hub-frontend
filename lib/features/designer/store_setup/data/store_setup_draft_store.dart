import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/media/media_picker.dart';
import '../../../../core/session/session.dart';
import '../../store_location/domain/store_location.dart';
import '../domain/store_setup_models.dart';

/// What the designer has typed and picked in store setup so far, step by
/// step, including half-filled fields. The screens fill themselves from it
/// and write every change back, so:
/// - Previous then Next does not empty a step;
/// - closing the app (or Android closing it while the gallery is open)
///   keeps the form: it is saved on the phone, text in preferences and
///   photos as files, and put back by [restore].
///
/// Cleared after publishing and on sign-out.
abstract final class StoreSetupDraftStore {
  static StoreBasicInfo? basicInfo;

  /// Basic Info → "Use my current location": the city and map pin the
  /// phone found, saved as the store location after publishing. This
  /// phone run only (after a restart the designer can set it again in
  /// My Profile → Store Location).
  static StoreLocation? location;
  static List<ServiceFormValues> services = const [];
  static List<PortfolioDraft> portfolio = const [];

  /// Turned off in tests (no phone storage there).
  static bool persist = true;

  static String? _restoredFor;
  static Timer? _saveTimer;
  static var _fileCount = 0;

  /// Photos already written, by identity → file name.
  static final _files = Map<PickedImage, String>.identity();

  static String get _owner => Session.user?.id ?? 'guest';
  static String get _key => 'storeSetupDraft.$_owner';

  /// Something was filled in and not published yet.
  static bool get hasDraft =>
      basicInfo != null || services.isNotEmpty || portfolio.isNotEmpty;

  /// Loads the saved draft once per account. Never throws.
  static Future<void> restore() async {
    if (!persist || _restoredFor == _owner) return;
    _restoredFor = _owner;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return;
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final dir = await _dir();
      Future<List<PickedImage>> images(Object? names) async => [
        for (final n in (names as List? ?? const []).cast<String>())
          ?await _readImage(dir, n),
      ];
      final info = json['basicInfo'] as Map<String, dynamic>?;
      basicInfo = info == null
          ? null
          : StoreBasicInfo(
              brandName: info['brandName'] as String? ?? '',
              tagline: info['tagline'] as String? ?? '',
              category: info['category'] as String? ?? '',
              experience: info['experience'] as String? ?? '',
              mobile: info['mobile'] as String? ?? '',
              studioAddress: info['studioAddress'] as String? ?? '',
            );
      services = [
        for (final m in (json['services'] as List? ?? const []).cast<Map>())
          ServiceFormValues(
            title: m['title'] as String? ?? '',
            category: m['category'] as String? ?? '',
            description: m['description'] as String? ?? '',
            price: m['price'] as String? ?? '',
            priceMax: m['priceMax'] as String? ?? '',
            delivery: m['delivery'] as String? ?? '',
            images: await images(m['images']),
          ),
      ];
      portfolio = [
        for (final m in (json['portfolio'] as List? ?? const []).cast<Map>())
          PortfolioDraft(
            title: m['title'] as String? ?? '',
            images: await images(m['images']),
          ),
      ];
    } catch (e) {
      debugPrint('Store setup draft not restored: $e');
    }
  }

  /// Call after every change; writes to the phone shortly after typing
  /// stops.
  static void changed() {
    if (!persist) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), () {
      unawaited(_save());
    });
  }

  static Future<void> _save() async {
    try {
      final dir = await _dir();
      final used = <String>{};
      Future<List<String>> names(List<PickedImage> images) async {
        final out = <String>[];
        for (final img in images) {
          final name = await _writeImage(dir, img);
          if (name != null) out.add(name);
        }
        used.addAll(out);
        return out;
      }

      final info = basicInfo;
      final json = {
        if (info != null)
          'basicInfo': {
            'brandName': info.brandName,
            'tagline': info.tagline,
            'category': info.category,
            'experience': info.experience,
            'mobile': info.mobile,
            'studioAddress': info.studioAddress,
          },
        'services': [
          for (final s in services)
            {
              'title': s.title,
              'category': s.category,
              'description': s.description,
              'price': s.price,
              'priceMax': s.priceMax,
              'delivery': s.delivery,
              'images': await names(s.images),
            },
        ],
        'portfolio': [
          for (final c in portfolio)
            {'title': c.title, 'images': await names(c.images)},
        ],
      };
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(json));
      // Photos removed from the form.
      if (dir != null) {
        for (final f in dir.listSync().whereType<File>()) {
          if (!used.contains(f.uri.pathSegments.last)) f.deleteSync();
        }
        _files.removeWhere((_, name) => !used.contains(name));
      }
    } catch (e) {
      debugPrint('Store setup draft not saved: $e');
    }
  }

  /// Published or signed out: forget the draft here and on the phone.
  static Future<void> clear() async {
    final owner = _key;
    _saveTimer?.cancel();
    basicInfo = null;
    location = null;
    services = const [];
    portfolio = const [];
    _files.clear();
    _restoredFor = null;
    if (!persist) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(owner);
      final dir = await _dir();
      if (dir != null && dir.existsSync()) dir.deleteSync(recursive: true);
    } catch (_) {
      // Nothing saved, or storage unavailable.
    }
  }

  /// Photos are saved as files on Android / iOS; on the web only the text
  /// is kept.
  static Future<Directory?> _dir() async {
    if (kIsWeb) return null;
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/store_setup_draft/$_owner');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  static Future<String?> _writeImage(Directory? dir, PickedImage img) async {
    if (dir == null) return null;
    final known = _files[img];
    if (known != null) return known;
    final ext = img.name.contains('.') ? img.name.split('.').last : 'jpg';
    final name =
        '${DateTime.now().microsecondsSinceEpoch}-${_fileCount++}.$ext';
    await File('${dir.path}/$name').writeAsBytes(img.bytes, flush: true);
    return _files[img] = name;
  }

  static Future<PickedImage?> _readImage(Directory? dir, String name) async {
    if (dir == null) return null;
    final file = File('${dir.path}/$name');
    if (!file.existsSync()) return null;
    final img = PickedImage(name: name, bytes: await file.readAsBytes());
    _files[img] = name;
    return img;
  }
}
