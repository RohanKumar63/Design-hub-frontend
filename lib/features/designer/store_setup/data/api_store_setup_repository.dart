import '../../../../core/media/media_picker.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/network/api_names.dart';
import '../domain/store_setup_models.dart';
import '../domain/store_setup_repository.dart';

/// Store setup against `/api/designer/setup`. The app collects every step
/// on the phone; publishing then:
/// 1. uploads each collection's photos (`POST /service-images`) and the
///    portfolio photos (`POST /portfolio/images?category=…`), at most 5 per
///    request, one request at a time (the server allows one upload per
///    designer at once);
/// 2. sends everything with the returned image ids to `POST /complete`,
///    which creates the store in one transaction.
///
/// Portfolio categories are sent as the designer named them on step 3.
/// Delivery is sent as "N days", like Add / Edit Collection.
class ApiStoreSetupRepository implements StoreSetupRepository {
  ApiStoreSetupRepository(this._api);

  final ApiClient _api;

  static const _base = '/api/designer/setup';

  @override
  Future<bool> needsSetup() async {
    final json = await _api.get('/api/auth/designer/me');
    final user = (json as Map<String, dynamic>)['user'] as Map?;
    return user?['setupRequired'] == true || user?['setupCompleted'] == false;
  }

  /// `GET /api/designer/setup/basic-info` → `{ basicInfo: { businessName,
  /// category, … } }`: the brand and category given at sign-up (the
  /// server keeps no address or phone yet; read when it does).
  @override
  Future<StoreBasicInfo?> loadSignupDetails() async {
    final json = await _api.get('$_base/basic-info');
    if (json is! Map<String, dynamic>) return null;
    final m = ApiMap(json).unwrap('data');
    final info = m.unwrap('basicInfo');
    String read(List<String> keys) =>
        info.str(keys).isNotEmpty ? info.str(keys) : m.str(keys);
    final digits = read(['phoneNumber', 'phone', 'mobile'])
        .replaceAll(RegExp(r'\D'), '');
    final result = StoreBasicInfo(
      brandName: read(['businessName', 'brandName']),
      category: read(['category']),
      experience: '',
      // Last 10 digits: "+919876543210" → "9876543210".
      mobile: digits.length > 10
          ? digits.substring(digits.length - 10)
          : digits,
      tagline: read(['tagline']),
      studioAddress: read(['studioAddress', 'address']),
    );
    final empty = [
      result.brandName,
      result.category,
      result.mobile,
      result.studioAddress,
    ].every((s) => s.isEmpty);
    return empty ? null : result;
  }

  @override
  Future<void> publish(StoreSetupDraft draft) async {
    final info = draft.basicInfo;
    if (info == null) {
      throw const StoreSetupException('Add your store details first.');
    }
    try {
      final services = <Map<String, dynamic>>[];
      for (final s in draft.services) {
        final ids = await _upload(
          '$_base/${ApiNames.collectionImages}',
          s.images,
        );
        services.add({
          'title': s.title,
          'description': s.description,
          'price': '${s.priceInr}.00',
          if (s.priceMaxInr case final max?) 'priceMax': '$max.00',
          'deliveryTime': '${s.deliveryDays} days',
          'images': [
            for (final id in ids) {'imageId': id},
          ],
        });
      }
      final portfolio = <Map<String, dynamic>>[];
      for (final c in draft.portfolio) {
        final ids = await _upload(
          '$_base/portfolio/images',
          c.images,
          query: {'category': c.title},
        );
        portfolio.add({
          'category': c.title,
          'images': [
            for (final id in ids) {'imageId': id},
          ],
        });
      }
      Future<void> complete({
        required bool withPhone,
        required bool withPriceMax,
      }) => _api.post(
        '$_base/complete',
        body: {
          'basicInfo': {
            'businessName': info.brandName,
            'category': info.category,
            'yearsOfExperience': yearsOf(info.experience),
            'tagline': info.tagline,
            'studioAddress': info.studioAddress,
            // For the admin's review only; the store never shows it.
            if (withPhone) 'phoneNumber': '+91${info.mobile}',
          },
          ApiNames.collectionsKey: withPriceMax
              ? services
              : [
                  for (final s in services)
                    Map<String, dynamic>.from(s)..remove('priceMax'),
                ],
          'portfolio': portfolio,
        },
      );
      var withPhone = true;
      var withPriceMax = true;
      while (true) {
        try {
          await complete(withPhone: withPhone, withPriceMax: withPriceMax);
          break;
        } on ApiException catch (e) {
          if (withPriceMax && rejectsServiceField(e)) {
            withPriceMax = false;
            continue;
          }
          if (withPhone && rejectsPhone(e)) {
            withPhone = false;
            continue;
          }
          rethrow;
        }
      }
    } on ApiException catch (e) {
      throw StoreSetupException(e.message);
    }
  }

  /// A 400 / 422 about an unexpected field in `basicInfo` (the phone).
  static bool rejectsPhone(ApiException e) {
    if (e.status != 400 && e.status != 422) return false;
    final m = e.message.toLowerCase();
    if (m.contains('service')) return false;
    return m.contains('phone') ||
        (m.contains('allowed') && (m.contains('basic') || m.contains('field')));
  }

  /// A 400 / 422 about an unexpected field in `services` (e.g. `priceMax`).
  static bool rejectsServiceField(ApiException e) {
    if (e.status != 400 && e.status != 422) return false;
    final m = e.message.toLowerCase();
    return m.contains('pricemax') ||
        (m.contains('service') &&
            (m.contains('allowed') || m.contains('field')));
  }

  /// Uploads [images] 5 at a time; returns the server's image ids in order.
  Future<List<String>> _upload(
    String path,
    List<PickedImage> images, {
    Map<String, String>? query,
  }) async {
    final ids = <String>[];
    for (var i = 0; i < images.length; i += 5) {
      final batch = images.skip(i).take(5);
      final json = await _api.upload(path, 'images', [
        for (final img in batch) UploadFile.bytes(img.name, img.bytes),
      ], query: query);
      for (final img in ((json as Map)['images'] as List? ?? const [])) {
        ids.add((img as Map)['imageId'] as String);
      }
    }
    return ids;
  }

  /// The app's experience ranges ("3–5 years", "10+ years", "Less than 1
  /// year") → whole years for the server: the lower end of the range.
  static int yearsOf(String range) {
    if (range.toLowerCase().startsWith('less')) return 0;
    return int.tryParse(RegExp(r'\d+').firstMatch(range)?.group(0) ?? '') ?? 0;
  }
}
