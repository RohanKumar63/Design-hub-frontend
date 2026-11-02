import '../../../../core/media/media_picker.dart';
import '../../../../core/network/api_client.dart';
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
/// The setup wizard has one portfolio list; it is sent as one category
/// named after the store's category (e.g. "Bridal Wear").
class ApiStoreSetupRepository implements StoreSetupRepository {
  ApiStoreSetupRepository(this._api);

  final ApiClient _api;

  static const _base = '/api/designer/setup';

  @override
  Future<bool> needsSetup() async {
    final json = await _api.get('/api/auth/designer/me');
    final user = (json as Map<String, dynamic>)['user'] as Map?;
    return user?['setupRequired'] == true;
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
          // One price on the server: the lowest of the app's range.
          'price': '${s.priceInr}.00',
          'deliveryTime': s.deliveryTime,
          'images': [
            for (final id in ids) {'imageId': id},
          ],
        });
      }
      final category = info.category.trim().isEmpty
          ? 'Portfolio'
          : info.category.trim();
      final portfolioIds = await _upload(
        '$_base/portfolio/images',
        draft.portfolio,
        query: {'category': category},
      );
      await _api.post(
        '$_base/complete',
        body: {
          'basicInfo': {
            'businessName': info.brandName,
            'category': info.category,
            'yearsOfExperience': yearsOf(info.experience),
            'tagline': info.tagline,
            'studioAddress': info.studioAddress,
          },
          ApiNames.collectionsKey: services,
          'portfolio': [
            if (portfolioIds.isNotEmpty)
              {
                'category': category,
                'images': [
                  for (final id in portfolioIds) {'imageId': id},
                ],
              },
          ],
        },
      );
    } on ApiException catch (e) {
      throw StoreSetupException(e.message);
    }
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
