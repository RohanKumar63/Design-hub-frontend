import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/mock/mock_scenario.dart';
import 'package:design_hub/features/designer/services/data/mock_designer_service_repository.dart';
import 'package:design_hub/features/designer/services/domain/designer_service.dart';

/// A store holds at most [maxStoreServices] New Arrivals (drafts and
/// switched-off ones count too); the 11th is refused.
void main() {
  setUp(() {
    MockScenario.current = MockScenario.normal;
    MockBackend.resetContent();
  });
  tearDown(MockBackend.resetContent);

  const draft = ServiceDraft(
    title: 'Kurta Set',
    category: 'Festive',
    description: 'Hand-finished festive kurta set.',
    price: 4000,
    priceMax: 6000,
    deliveryDays: 5,
  );

  test(
    'the store can fill up to the limit, then the next is refused',
    () async {
      const repo = MockDesignerServiceRepository();
      var count = (await repo.loadServices()).length;
      expect(count, lessThan(maxStoreServices));
      while (count < maxStoreServices) {
        await repo.createService(draft);
        count++;
      }
      expect((await repo.loadServices()).length, maxStoreServices);
      await expectLater(
        repo.createService(draft),
        throwsA(isA<ServiceLimitException>()),
      );
      expect((await repo.loadServices()).length, maxStoreServices);

      // Deleting one frees a place.
      final first = (await repo.loadServices()).first;
      await repo.deleteService(first.id);
      await repo.createService(draft);
      expect((await repo.loadServices()).length, maxStoreServices);
    },
  );

  test('the limit message names the number', () {
    expect(serviceLimitMessage, contains('$maxStoreServices'));
    expect(maxStoreServices, 10);
  });
}
