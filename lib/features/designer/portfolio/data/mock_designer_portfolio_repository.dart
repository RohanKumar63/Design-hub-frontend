import '../../../../core/media/memory_images.dart';
import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../content/domain/content_models.dart';
import '../domain/designer_portfolio.dart';

/// The signed-in designer's portfolio categories, edited straight in
/// [MockBackend]: they are the collections customers see on the store's
/// Portfolio page, so every change shows there at once. Picked photos are
/// "uploaded" to [MemoryImages].
class MockDesignerPortfolioRepository implements DesignerPortfolioRepository {
  const MockDesignerPortfolioRepository({
    this.simulateError = false,
    this.simulateEmpty = false,
  });

  final bool simulateError;
  final bool simulateEmpty;

  List<MockCollection> get _rows =>
      MockBackend.designer(MockBackend.currentDesignerId)!.collections;

  Future<void> _guard([int ms = 400]) async {
    await fakeDelay(ms);
    if (simulateError) throw Exception('Mock error');
  }

  int _indexOf(String id) {
    final i = _rows.indexWhere((c) => c.id == id);
    if (i < 0) throw PortfolioCategoryNotFoundException(id);
    return i;
  }

  static PortfolioCategory _toDomain(MockCollection c) => PortfolioCategory(
    id: c.id,
    title: c.title,
    photoUrls: List.unmodifiable(c.photoUrls),
  );

  /// Rows are replaced, never changed in place: the starting collections
  /// are shared between mock designers.
  PortfolioCategory _put(int i, MockCollection row) {
    MockBackend.beforeChange();
    _rows[i] = row;
    return _toDomain(row);
  }

  /// Trimmed, valid and not used by another category of this designer.
  String _checkTitle(String title, {String? exceptId}) {
    final t = title.trim();
    if (t.isEmpty || t.length > maxPortfolioTitle) {
      throw ArgumentError('Invalid title');
    }
    final taken = _rows.any(
      (c) => c.id != exceptId && c.title.toLowerCase() == t.toLowerCase(),
    );
    if (taken) throw DuplicateCategoryException(t);
    return t;
  }

  static List<String> _upload(List<DraftMedia> images) => [
    for (final m in images)
      switch (m) {
        RemoteMedia(:final url) => url,
        LocalMedia(:final image) => MemoryImages.put(image.bytes),
      },
  ];

  @override
  Future<List<PortfolioCategory>> loadCategories() async {
    await _guard();
    if (simulateEmpty) return const [];
    return _rows.map(_toDomain).toList();
  }

  @override
  Future<PortfolioCategory> loadCategory(String id) async {
    await _guard(300);
    return _toDomain(_rows[_indexOf(id)]);
  }

  @override
  Future<PortfolioCategory> createCategory({
    required String title,
    required List<DraftMedia> images,
  }) async {
    await _guard(700);
    if (images.isEmpty) throw ArgumentError('Add at least one image');
    final name = _checkTitle(title);
    final row = MockCollection(
      MockBackend.newId(MockBackend.currentDesignerId, 'category'),
      name,
      _upload(images),
    );
    MockBackend.beforeChange();
    _rows.add(row);
    return _toDomain(row);
  }

  @override
  Future<PortfolioCategory> renameCategory(String id, String title) async {
    await _guard(300);
    final i = _indexOf(id);
    final name = _checkTitle(title, exceptId: id);
    return _put(i, MockCollection(id, name, _rows[i].photoUrls));
  }

  @override
  Future<PortfolioCategory> addImages(
    String id,
    List<DraftMedia> images,
  ) async {
    await _guard(700);
    final i = _indexOf(id);
    final row = _rows[i];
    return _put(
      i,
      MockCollection(id, row.title, [...row.photoUrls, ..._upload(images)]),
    );
  }

  @override
  Future<PortfolioCategory> removeImage(String id, String imageUrl) async {
    await _guard(300);
    final i = _indexOf(id);
    final row = _rows[i];
    return _put(
      i,
      MockCollection(id, row.title, [...row.photoUrls]..remove(imageUrl)),
    );
  }

  @override
  Future<void> deleteCategory(String id) async {
    await _guard(300);
    final i = _indexOf(id);
    MockBackend.beforeChange();
    _rows.removeAt(i);
  }
}
