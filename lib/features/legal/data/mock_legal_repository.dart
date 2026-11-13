import '../../../core/mock/fake_delay.dart';
import '../domain/legal.dart';
import 'legal_texts.dart';

/// The bundled legal documents ([LegalTexts]): customer and designer Terms
/// & Conditions and Privacy Policy. App content, so it is shown in every
/// build (mock and API).
class MockLegalRepository implements LegalRepository {
  const MockLegalRepository({this.simulateError = false});

  final bool simulateError;

  @override
  Future<LegalDocument> load(LegalDoc doc) async {
    await fakeDelay(300);
    if (simulateError) throw Exception('Mock error');
    return LegalTexts.of(doc);
  }
}
