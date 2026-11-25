import 'package:flutter_test/flutter_test.dart';

import 'package:design_hub/core/mock/mock_backend.dart';
import 'package:design_hub/core/mock/mock_coupon_offers.dart';
import 'package:design_hub/core/session/session.dart';
import 'package:design_hub/core/session/user_role.dart';
import 'package:design_hub/features/designer/insights/data/mock_designer_insights_repository.dart';
import 'package:design_hub/features/designer/insights/domain/insights.dart';
import 'package:design_hub/features/designer/profile/data/mock_designer_profile_repository.dart';
import 'package:design_hub/features/designer/shell/data/mock_designer_account_repository.dart';
import 'package:design_hub/features/designer/store_location/data/mock_store_location_repository.dart';
import 'package:design_hub/features/user/designer_profile/data/mock_designer_repository.dart';
import 'package:design_hub/features/user/discovery/data/mock_discovery_repository.dart';
import 'package:design_hub/features/user/rewards/data/mock_wallet_repository.dart';

/// Production (`USE_MOCK=false`) turns [MockBackend.sampleData] off. Even
/// the parts that are not connected to the server yet must then show only
/// the signed-in account's own data or nothing: never the sample stores,
/// coins, coupons, analytics or addresses.
void main() {
  const designer = SignedInUser(
    id: '15',
    role: UserRole.designer,
    fullName: 'Rohit Verma',
    email: 'rohitcouture@gmail.com',
    city: 'Mumbai',
    designerId: '15',
  );

  setUp(() {
    MockBackend.sampleData = false;
    MockWalletRepository.reset(); // re-seeds coins and coupons: empty now
    MockDesignerProfileRepository.reset();
    MockStoreLocationRepository.reset();
    Session.signIn(designer);
  });

  tearDown(() {
    Session.signOut();
    MockBackend.sampleData = true;
    MockWalletRepository.reset();
    MockDesignerProfileRepository.reset();
    MockStoreLocationRepository.reset();
  });

  test('customer side: no sample stores, follows, coins or coupons', () async {
    expect(MockBackend.designers, isEmpty);
    expect(MockBackend.designer('aarna-couture'), isNull);

    final home = await const MockDiscoveryRepository().loadHomeFeed(
      city: 'Mumbai',
    );
    expect(home.topDesigners, isEmpty);
    expect(home.nearbyDesigners, isEmpty);
    expect(home.reels, isEmpty);
    final found = await const MockDiscoveryRepository().searchDesigners(
      query: '',
      city: 'Mumbai',
    );
    expect(found, isEmpty);
    await expectLater(
      const MockDesignerRepository().loadProfile('aarna-couture'),
      throwsA(anything),
    );
    expect(MockBackend.initialFollowing, isEmpty);

    final wallet = await const MockWalletRepository().loadWallet();
    expect(wallet.totalCoins, 0);
    expect(wallet.byDesigner, isEmpty);
    expect(wallet.activity, isEmpty);
    expect(await const MockWalletRepository().loadMyCoupons(), isEmpty);
    expect(MockCouponOffers.of('aarna-couture'), isEmpty);
  });

  test('designer side: own account only, nothing invented', () async {
    final account = await const MockDesignerAccountRepository().loadAccount();
    expect(account.name, 'Rohit Verma');
    expect(account.storeId, '15');
    expect(account.unreadNotifications, 0);

    final profile = await const MockDesignerProfileRepository().loadProfile();
    expect(profile.fullName, 'Rohit Verma');
    expect(profile.displayName, isEmpty);
    expect(profile.bio, isEmpty);

    final location = await const MockStoreLocationRepository().load();
    expect(location.storeName, isEmpty);
    expect(location.addressLine, isEmpty);

    final stats = await const MockDesignerInsightsRepository().loadAnalytics(
      AnalyticsPeriod.values.first,
    );
    expect(stats.profileViews, 0);
    expect(stats.topContent, isEmpty);
  });
}
