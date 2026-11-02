import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../content/domain/content_models.dart';
import '../../store_setup/data/api_designer_store.dart';
import '../domain/designer_portfolio.dart';

/// The designer's portfolio categories against
/// `/api/designer/store/portfolio`. Photos are uploaded to
/// `/portfolio/images?category=…`, then the category is saved with the list
/// of its image ids (`PUT` replaces the list, so adding / removing a photo
/// sends the whole new list).
class ApiDesignerPortfolioRepository implements DesignerPortfolioRepository {
  ApiDesignerPortfolioRepository(this._store);

  final ApiDesignerStore _store;

  static const _path = '${ApiDesignerStore.base}/portfolio';

  @override
  Future<List<PortfolioCategory>> loadCategories() async {
    final store = await _store.load();
    return [
      for (final c in store.list(['portfolio'])) _category(c),
    ];
  }

  @override
  Future<PortfolioCategory> loadCategory(String id) async {
    final all = await loadCategories();
    return all.firstWhere(
      (c) => c.id == id,
      orElse: () => throw PortfolioCategoryNotFoundException(id),
    );
  }

  @override
  Future<PortfolioCategory> createCategory({
    required String title,
    required List<DraftMedia> images,
  }) async {
    final name = title.trim();
    final all = await loadCategories();
    if (all.any((c) => c.title.toLowerCase() == name.toLowerCase())) {
      throw DuplicateCategoryException(name);
    }
    final ids = await _ids(name, images);
    try {
      await _store.api.post(_path, body: _body(name, ids));
    } on ApiException catch (e) {
      if (e.status == 409) throw DuplicateCategoryException(name);
      rethrow;
    }
    final after = await loadCategories();
    return after.lastWhere((c) => c.title == name, orElse: () => after.last);
  }

  @override
  Future<PortfolioCategory> renameCategory(String id, String title) async {
    final c = await loadCategory(id);
    return _save(id, title.trim(), [
      for (final u in c.photoUrls) imageIdFromUrl(u),
    ]);
  }

  @override
  Future<PortfolioCategory> addImages(
    String id,
    List<DraftMedia> images,
  ) async {
    final c = await loadCategory(id);
    final added = await _ids(c.title, images);
    return _save(id, c.title, [
      for (final u in c.photoUrls) imageIdFromUrl(u),
      ...added,
    ]);
  }

  @override
  Future<PortfolioCategory> removeImage(String id, String imageUrl) async {
    final c = await loadCategory(id);
    final gone = imageIdFromUrl(imageUrl);
    return _save(id, c.title, [
      for (final u in c.photoUrls)
        if (imageIdFromUrl(u) != gone) imageIdFromUrl(u),
    ]);
  }

  @override
  Future<void> deleteCategory(String id) async {
    try {
      await _store.api.delete('$_path/$id');
    } on ApiException catch (e) {
      if (e.status == 404) throw PortfolioCategoryNotFoundException(id);
      rethrow;
    }
  }

  Future<List<String>> _ids(String category, List<DraftMedia> images) =>
      _store.imageIds('$_path/images', images, query: {'category': category});

  Future<PortfolioCategory> _save(
    String id,
    String title,
    List<String> ids,
  ) async {
    try {
      await _store.api.put('$_path/$id', body: _body(title, ids));
    } on ApiException catch (e) {
      if (e.status == 404) throw PortfolioCategoryNotFoundException(id);
      if (e.status == 409) throw DuplicateCategoryException(title);
      rethrow;
    }
    return loadCategory(id);
  }

  static Map<String, dynamic> _body(String title, List<String> ids) => {
    'category': title,
    'images': [
      for (final id in ids) {'imageId': id},
    ],
  };

  static PortfolioCategory _category(ApiMap m) => PortfolioCategory(
    id: m.str(['id', 'categoryId']),
    title: m.str(['category', 'title', 'name']),
    photoUrls: [
      for (final i in m.list(['images'])) imageOf(i).url,
    ],
  );
}
