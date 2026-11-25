import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:design_hub/core/media/media_picker.dart';
import 'package:design_hub/features/designer/store_setup/data/store_setup_draft_store.dart';
import 'package:design_hub/features/designer/store_setup/domain/store_setup_models.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StoreSetupDraftStore.persist = true;
  });
  tearDown(() => StoreSetupDraftStore.persist = false);

  test('the form survives an app restart, photos included', () async {
    final photo = PickedImage(
      name: 'a.jpg',
      bytes: Uint8List.fromList([1, 2, 3]),
    );
    StoreSetupDraftStore.basicInfo = const StoreBasicInfo(
      brandName: 'Asha Studio',
      category: 'Bridal Wear',
      experience: '',
      mobile: '9876543210',
    );
    StoreSetupDraftStore.services = [
      ServiceFormValues(title: 'Lehenga', price: '15', images: [photo]),
    ];
    StoreSetupDraftStore.portfolio = [
      PortfolioDraft(title: 'Sarees', images: [photo]),
    ];
    StoreSetupDraftStore.changed();
    await Future<void>.delayed(const Duration(milliseconds: 600));

    // App closed: memory is gone, the phone still has it.
    final saved = (await SharedPreferences.getInstance()).getString(
      'storeSetupDraft.guest',
    );
    expect(saved, contains('Asha Studio'));
    StoreSetupDraftStore.basicInfo = null;
    StoreSetupDraftStore.services = const [];
    StoreSetupDraftStore.portfolio = const [];

    await StoreSetupDraftStore.restore();
    expect(StoreSetupDraftStore.basicInfo?.brandName, 'Asha Studio');
    expect(StoreSetupDraftStore.basicInfo?.mobile, '9876543210');
    final s = StoreSetupDraftStore.services.single;
    expect(s.title, 'Lehenga');
    expect(s.price, '15');
    expect(s.images.single.bytes, [1, 2, 3]);
    expect(StoreSetupDraftStore.portfolio.single.images, hasLength(1));

    // Published / signed out: nothing left on the phone.
    await StoreSetupDraftStore.clear();
    expect(
      (await SharedPreferences.getInstance()).getString(
        'storeSetupDraft.guest',
      ),
      isNull,
    );
  });
}
