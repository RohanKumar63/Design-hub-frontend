/// Everything the Profile tab renders. All values come from the backend.
class UserProfile {
  const UserProfile({
    required this.fullName,
    required this.city,
    required this.country,
    required this.avatarUrl,
    required this.walletBalance,
    required this.wishlistCount,
    required this.coinBalance,
    required this.profileCompletion,
    this.email,
  });

  final String fullName;
  final String? email;
  final String city;
  final String country;

  /// Picture URL from the backend (mock data may use a bundled asset path).
  final String? avatarUrl;

  /// Wallet balance in rupees.
  final num walletBalance;
  final int wishlistCount;

  /// Reward coins (Coins page).
  final int coinBalance;

  /// 0.0 – 1.0. The "Complete your profile" banner shows while below 1.
  final double profileCompletion;

  bool get isComplete => profileCompletion >= 1;
}
