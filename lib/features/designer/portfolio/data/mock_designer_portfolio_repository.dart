import '../../../../core/media/memory_images.dart';
import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../../content/domain/content_models.dart';
import '../domain/designer_portfolio.dart';

/// The signed-in designer's portfolio, edited straight in [MockBackend]: the
/// visible pictures are what customers see in the store's Portfolio
/// (grouped by category), so every change shows there at once.
class MockDesignerPortfolioRepository implements DesignerPortfolioRepository {
  const MockDesignerPortfolioRepository({this.simulateError = false});

  final bool simulateError;

  List<MockPortfolioImage> get _rows =>
      MockBackend.designer(MockBackend.currentDesignerId)!.portfolio;

  Future<void> _guard([int ms = 400]) async {
    await fakeDelay(ms);
    if (simulateError) throw Exception('Mock error');
  }

  int _indexOf(String id) {
    final i = _rows.indexWhere((p) => p.id == id);
    if (i < 0) throw PortfolioImageNotFoundException(id);
    return i;
  }

  static PortfolioCategory _category(String id) => PortfolioCategory(
    id: id,
    label: MockBackend.portfolioCategories[id] ?? id,
  );

  PortfolioImage _toDomain(int i) {
    final p = _rows[i];
    return PortfolioImage(
      id: p.id,
      title: p.title,
      category: _category(p.categoryId),
      imageUrl: p.imageUrl.isEmpty ? null : p.imageUrl,
      position: i + 1,
      description: p.description,
      tags: p.tags,
      visible: p.visible,
    );
  }

  @override
  Future<List<PortfolioImage>> loadPortfolio() async {
    await _guard();
    return [for (var i = 0; i < _rows.length; i++) _toDomain(i)];
  }

  @override
  Future<PortfolioImage> loadImage(String id) async {
    await _guard(300);
    return _toDomain(_indexOf(id));
  }

  @override
  Future<List<PortfolioCategory>> loadCategories() async {
    await _guard(150);
    return [
      for (final id in MockBackend.portfolioCategories.keys) _category(id),
    ];
  }

  @override
  Future<PortfolioImage> createImage(PortfolioImageDraft draft) async {
    await _guard(700);
    if (_rows.length >= maxPortfolioImages) {
      throw const PortfolioFullException();
    }
    _check(draft);
    final id = MockBackend.newId(MockBackend.currentDesignerId, 'pf');
    MockBackend.beforeChange();
    _rows.insert(
      _clampIndex(draft.position, _rows.length + 1),
      _row(id, draft),
    );
    return _toDomain(_indexOf(id));
  }

  @override
  Future<PortfolioImage> updateImage(
    String id,
    PortfolioImageDraft draft,
  ) async {
    await _guard(700);
    _check(draft);
    final i = _indexOf(id);
    MockBackend.beforeChange();
    _rows.removeAt(i);
    _rows.insert(
      _clampIndex(draft.position, _rows.length + 1),
      _row(id, draft),
    );
    return _toDomain(_indexOf(id));
  }

  @override
  Future<void> deleteImage(String id) async {
    await _guard(300);
    final i = _indexOf(id);
    MockBackend.beforeChange();
    _rows.removeAt(i);
  }

  @override
  Future<void> setVisible(String id, {required bool visible}) async {
    await _guard(250);
    final i = _indexOf(id);
    final p = _rows[i];
    MockBackend.beforeChange();
    _rows[i] = MockPortfolioImage(
      id: p.id,
      title: p.title,
      categoryId: p.categoryId,
      imageUrl: p.imageUrl,
      description: p.description,
      tags: p.tags,
      visible: visible,
    );
  }

  @override
  Future<void> moveImage(String id, int position) async {
    await _guard(250);
    final i = _indexOf(id);
    MockBackend.beforeChange();
    final row = _rows.removeAt(i);
    _rows.insert(_clampIndex(position, _rows.length + 1), row);
  }

  // ---- "Server" rules ----

  static int _clampIndex(int position, int slots) =>
      (position - 1).clamp(0, slots - 1);

  static void _check(PortfolioImageDraft d) {
    if (d.title.trim().isEmpty || d.title.length > maxPortfolioTitle) {
      throw ArgumentError('Invalid title');
    }
    if (d.description.trim().isEmpty ||
        d.description.length > maxPortfolioDescription) {
      throw ArgumentError('Invalid description');
    }
    if (!MockBackend.portfolioCategories.containsKey(d.categoryId)) {
      throw ArgumentError('Unknown category');
    }
  }

  static MockPortfolioImage _row(String id, PortfolioImageDraft d) =>
      MockPortfolioImage(
        id: id,
        title: d.title.trim(),
        categoryId: d.categoryId,
        imageUrl: switch (d.image) {
          RemoteMedia(:final url) => url,
          LocalMedia(:final image) => MemoryImages.put(image.bytes),
        },
        description: d.description.trim(),
        tags: d.tags,
        visible: d.visible,
      );
}
