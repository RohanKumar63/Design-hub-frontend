import '../../../../core/session/session.dart';
import '../../account/domain/user_account.dart';
import '../../rewards/domain/wallet.dart';
import '../domain/profile_repository.dart';
import '../domain/user_profile.dart';

/// Customer profile header from the live account and wallet endpoints.
class ApiProfileRepository implements ProfileRepository {
  const ApiProfileRepository({
    required this.userAccount,
    required this.wallet,
  });

  final UserAccountRepository userAccount;
  final WalletRepository wallet;

  @override
  Future<UserProfile> loadProfile() async {
    final (details, coins) = await (
      userAccount.loadDetails(),
      wallet.loadWallet().then((w) => w.totalCoins).catchError((_) => 0),
    ).wait;
    return UserProfile(
      fullName: details.fullName,
      email: details.email,
      city: details.city,
      country: Session.country,
      avatarUrl: details.avatarUrl,
      walletBalance: 0,
      wishlistCount: 0,
      coinBalance: coins,
      profileCompletion: details.completion,
    );
  }
}
