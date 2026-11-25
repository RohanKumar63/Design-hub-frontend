import '../../../../core/media/media_picker.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../content/domain/content_models.dart';

/// The signed-in designer's live store (`/api/designer/store`), shared by
/// the collections and portfolio repositories:
/// - [load]: `GET /api/designer/store` (store, services, portfolio);
/// - [uploadImages]: photos for services or a portfolio category, at most
///   5 per request, one request at a time;
/// - [imageIds]: the ids for a draft's photos (already uploaded ones keep
///   their id, new ones are uploaded).
class ApiDesignerStore {
  ApiDesignerStore(this.api);

  final ApiClient api;

  static const base = '/api/designer/store';

  Future<ApiMap> load() async {
    final json = await api.get(base) as Map<String, dynamic>;
    return ApiMap(json).unwrap('store');
  }

  /// The store's category (e.g. "Bridal Wear"), shown on its collections.
  static String categoryOf(ApiMap store) => store.unwrap('basicInfo').str([
    'category',
    'storeCategory',
  ], 'Collection');

  Future<List<String>> uploadImages(
    String path,
    List<PickedImage> images, {
    Map<String, String>? query,
  }) async {
    final ids = <String>[];
    for (var i = 0; i < images.length; i += 5) {
      final json = await api.upload(path, 'images', [
        for (final img in images.skip(i).take(5))
          UploadFile.bytes(img.name, img.bytes),
      ], query: query);
      ids.addAll([
        for (final m in ApiMap(json as Map<String, dynamic>).list(['images']))
          imageOf(m).id,
      ]);
    }
    return ids;
  }

  /// Ids for [media] in order: kept photos from their URL, picked ones
  /// uploaded to [path].
  Future<List<String>> imageIds(
    String path,
    List<DraftMedia> media, {
    Map<String, String>? query,
  }) async {
    final picked = [
      for (final m in media)
        if (m is LocalMedia) m.image,
    ];
    final uploaded = await uploadImages(path, picked, query: query);
    var next = 0;
    return [
      for (final m in media)
        switch (m) {
          RemoteMedia(:final url) => imageIdFromUrl(url),
          LocalMedia() => uploaded[next++],
        },
    ];
  }
}
