/// The social networks a designer can link, in display order.
enum SocialNetwork {
  youtube('YouTube'),
  facebook('Facebook'),
  pinterest('Pinterest'),
  other('Other (Website/Behance)');

  const SocialNetwork(this.label);

  final String label;
}

/// The designer's public profile (name, contact details, bio, links, photos).
class DesignerProfile {
  const DesignerProfile({
    required this.fullName,
    required this.displayName,
    required this.profession,
    required this.location,
    required this.email,
    required this.phone,
    required this.bio,
    this.assistantPhone = '',
    this.website,
    this.socialLinks = const {},
    this.avatarUrl,
    this.bannerUrl,
    this.bannerTitle,
    this.bannerSubtitle,
    this.isVerified = false,
  });

  final String fullName;

  /// Brand or studio name shown to clients.
  final String displayName;
  final String profession;
  final String location;
  final String email;
  final String phone;

  /// Optional number of the store assistant customers can call; empty =
  /// none.
  final String assistantPhone;
  final String bio;
  final String? website;

  /// Profile links by network. Missing networks are simply not linked.
  final Map<SocialNetwork, String> socialLinks;

  /// Picture URLs from the backend (mock uses asset paths).
  final String? avatarUrl;
  final String? bannerUrl;
  final String? bannerTitle;
  final String? bannerSubtitle;
  final bool isVerified;

  DesignerProfile copyWith({
    String? fullName,
    String? displayName,
    String? profession,
    String? location,
    String? email,
    String? phone,
    String? assistantPhone,
    String? bio,
    String? website,
    Map<SocialNetwork, String>? socialLinks,
    String? avatarUrl,
    String? bannerUrl,
  }) => DesignerProfile(
    fullName: fullName ?? this.fullName,
    displayName: displayName ?? this.displayName,
    profession: profession ?? this.profession,
    location: location ?? this.location,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    assistantPhone: assistantPhone ?? this.assistantPhone,
    bio: bio ?? this.bio,
    website: website ?? this.website,
    socialLinks: socialLinks ?? this.socialLinks,
    avatarUrl: avatarUrl ?? this.avatarUrl,
    bannerUrl: bannerUrl ?? this.bannerUrl,
    bannerTitle: bannerTitle,
    bannerSubtitle: bannerSubtitle,
    isVerified: isVerified,
  );
}
