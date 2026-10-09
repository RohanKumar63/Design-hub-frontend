/// The signed-in designer, as shown in the header of every designer page.
class DesignerAccount {
  const DesignerAccount({
    required this.name,
    required this.avatarUrl,
    required this.unreadNotifications,
  });

  final String name;

  /// Profile photo URL from the backend (mock uses an asset path).
  final String? avatarUrl;
  final int unreadNotifications;
}

/// Source of [DesignerAccount]. Mock now, backend later.
abstract interface class DesignerAccountRepository {
  Future<DesignerAccount> loadAccount();
}
