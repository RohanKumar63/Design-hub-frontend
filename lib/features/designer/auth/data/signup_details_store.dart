import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../store_location/domain/store_location.dart';

/// What a designer gave at sign-up that store setup asks for again
/// (brand, category, mobile, address and the "Use my current location"
/// pin). Never the password or GST number.
class SignupDetails {
  const SignupDetails({
    this.brandName = '',
    this.category = '',
    this.mobile = '',
    this.address = '',
    this.location,
  });

  final String brandName;
  final String category;

  /// 10 digits, no +91.
  final String mobile;
  final String address;

  /// From "Use my current location" at sign-up; `null` when typed by hand.
  final StoreLocation? location;

  Map<String, dynamic> toJson() => {
    'brandName': brandName,
    'category': category,
    'mobile': mobile,
    'address': address,
    if (location case final l?)
      'location': {
        'area': l.area,
        'city': l.city,
        'pincode': l.pincode,
        'latitude': l.latitude,
        'longitude': l.longitude,
      },
  };

  factory SignupDetails.fromJson(Map<String, dynamic> j) {
    final l = j['location'] as Map<String, dynamic>?;
    return SignupDetails(
      brandName: j['brandName'] as String? ?? '',
      category: j['category'] as String? ?? '',
      mobile: j['mobile'] as String? ?? '',
      address: j['address'] as String? ?? '',
      location: l == null
          ? null
          : StoreLocation(
              storeName: j['brandName'] as String? ?? '',
              addressLine: j['address'] as String? ?? '',
              area: l['area'] as String? ?? '',
              city: l['city'] as String? ?? '',
              pincode: l['pincode'] as String? ?? '',
              latitude: (l['latitude'] as num?)?.toDouble(),
              longitude: (l['longitude'] as num?)?.toDouble(),
            ),
    );
  }
}

/// Keeps [SignupDetails] on the phone, per email, from sign-up until the
/// approved designer sets up their store, so Basic Info is filled in.
/// The server keeps only the brand and category so far
/// (`GET /api/designer/setup/basic-info`); this covers the rest on the
/// same phone. Storage errors are ignored: the form is simply not filled.
abstract final class SignupDetailsStore {
  static String _key(String email) =>
      'designerSignup.${email.trim().toLowerCase()}';

  /// Set in tests (no plugin) to keep details in memory.
  static Map<String, SignupDetails>? memory;

  static Future<void> save(String email, SignupDetails details) async {
    if (email.trim().isEmpty) return;
    if (memory case final m?) {
      m[_key(email)] = details;
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key(email), jsonEncode(details.toJson()));
    } catch (_) {
      // Not saved: store setup just starts empty.
    }
  }

  static Future<SignupDetails?> load(String email) async {
    if (email.trim().isEmpty) return null;
    if (memory case final m?) return m[_key(email)];
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(email));
      return raw == null
          ? null
          : SignupDetails.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// After the store is published the details are no longer needed.
  static Future<void> clear(String email) async {
    if (memory case final m?) {
      m.remove(_key(email));
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key(email));
    } catch (_) {}
  }
}
