import '../../../../core/mock/fake_delay.dart';
import '../domain/designer_catalog_repository.dart';

/// Local fixture with a fake delay. [simulateError] makes every call throw.
class MockDesignerCatalogRepository implements DesignerCatalogRepository {
  const MockDesignerCatalogRepository({this.simulateError = false});

  final bool simulateError;

  Future<List<String>> _list(List<String> items) async {
    await fakeDelay(150);
    if (simulateError) throw Exception('Mock error');
    return items;
  }

  @override
  Future<List<String>> loadCategories() => _list(const [
    'Bridal Wear',
    'Ethnic Wear',
    'Western Wear',
    'Indo-Western',
    'Occasion Wear',
    'Custom Design',
    'Accessories',
  ]);

  @override
  Future<List<String>> loadExperienceRanges() => _list(const [
    'Less than 1 year',
    '1–3 years',
    '3–5 years',
    '5–10 years',
    '10+ years',
  ]);

  @override
  Future<List<String>> loadProfessions() => _list(const [
    'Fashion Designer',
    'Fashion Stylist',
    'Costume Designer',
    'Tailor / Couturier',
    'Textile Designer',
    'Jewellery Designer',
  ]);

  @override
  Future<List<String>> loadDeliveryTimes() => _list(const [
    '1–3 days',
    '4–7 days',
    '1–2 weeks',
    '2–4 weeks',
    '1+ month',
  ]);
}
