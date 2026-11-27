import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/session/session.dart';
import '../../designer_profile/domain/designer_profile.dart';
import '../../designer_profile/domain/designer_repository.dart';
import '../../discovery/domain/discovery_models.dart';
import '../domain/wishlist_repository.dart';

/// Device-persisted wishlist for real-API builds until a backend `/wishlist`
/// route exists.
///
/// Stores saved designer IDs per customer in [SharedPreferences] and resolves
/// store cards through [DesignerRepository.loadProfile].
class ApiWishlistRepository implements WishlistRepository {
  ApiWishlistRepository(this._designers);

  final DesignerRepository _designers;

  /// In-memory mirror per user ID (also acts as fallback if prefs fail).
  final Map<String, List<String>> _memory = {};

  static String? _userKey() {
    if (!Session.isSignedIn || Session.isGuest) return null;
    final id = Session.user?.id.trim() ?? '';
    return id.isEmpty ? null : 'wishlist_ids_v1_$id';
  }

  Future<List<String>> _readOrder() async {
    final key = _userKey();
    if (key == null) return const [];
    final cached = _memory[key];
    if (cached != null) return List.of(cached);
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(key) ?? const <String>[];
      _memory[key] = List.of(list);
      return list;
    } catch (_) {
      return const [];
    }
  }

  Future<void> _writeOrder(String key, List<String> ids) async {
    _memory[key] = List.of(ids);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(key, ids);
    } catch (_) {
      // Kept in memory for the current run.
    }
  }

  @override
  Future<Set<String>> loadSavedIds() async => {...await _readOrder()};

  @override
  Future<List<DesignerSummary>> loadWishlist() async {
    final ids = await _readOrder();
    if (ids.isEmpty) return const [];
    final loaded = await Future.wait([
      for (final id in ids.reversed) _loadCard(id),
    ]);
    return [for (final card in loaded) ?card];
  }

  Future<DesignerSummary?> _loadCard(String id) async {
    try {
      final p = await _designers.loadProfile(id);
      return _toSummary(p);
    } catch (_) {
      return null;
    }
  }

  static DesignerSummary _toSummary(DesignerProfile p) => DesignerSummary(
    id: p.id,
    name: p.name,
    city: p.area,
    rating: p.rating,
    reviewCount: p.reviewCount,
    distanceKm: p.distanceKm,
    tags: p.categories,
    imageUrl: p.bannerUrl,
    latitude: p.latitude,
    longitude: p.longitude,
    followerCount: p.followerCount,
    category: p.categories.join(' · '),
    description: p.tagline.isNotEmpty ? p.tagline : p.bio,
    logoUrl: p.logoUrl,
    isVerified: p.isVerified,
  );

  @override
  Future<void> setSaved(String designerId, {required bool saved}) async {
    final key = _userKey();
    if (key == null) return;
    final list = [...await _readOrder()];
    list.remove(designerId);
    if (saved) list.add(designerId);
    await _writeOrder(key, list);
  }
}
