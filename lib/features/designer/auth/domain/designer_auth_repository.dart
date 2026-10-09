/// Where a designer is in the review process.
enum VerificationStatus {
  /// Details submitted, our team is checking them.
  underReview,

  /// Approved: the designer can set up their store.
  approved,
}

/// Everything collected on the designer sign-up form.
class DesignerRegistration {
  const DesignerRegistration({
    required this.fullName,
    required this.email,
    required this.password,
    required this.brandName,
    required this.category,
    required this.gstNumber,
    required this.address,
  });

  final String fullName;
  final String email;
  final String password;
  final String brandName;
  final String category;
  final String gstNumber;
  final String address;
}

/// Designer account calls. The mock is swapped for a real data source later
/// without touching the screens.
abstract interface class DesignerAuthRepository {
  /// Creates the account and submits it for review. Throws `AuthException`
  /// with a user-safe message when the backend rejects it.
  Future<void> register(DesignerRegistration registration);

  Future<VerificationStatus> loadVerificationStatus();
}
