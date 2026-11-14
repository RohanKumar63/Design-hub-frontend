import '../../../../core/mock/fake_delay.dart';
import '../../../../core/mock/mock_backend.dart';
import '../domain/designer_profile.dart';
import '../domain/designer_repository.dart';

/// Builds each store page from that designer's own [MockBackend] row, so the
/// store always matches the card, post or reel that was tapped. Unknown ids
/// throw [DesignerNotFoundException]. Toggle [simulateError] for the error
/// state.
class MockDesignerRepository implements DesignerRepository {
  const MockDesignerRepository({this.simulateError = false});

  final bool simulateError;

  @override
  Future<DesignerProfile> loadProfile(String id) async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    final d = MockBackend.designer(id);
    if (d == null) throw DesignerNotFoundException(id);
    return toProfile(d);
  }

  @override
  Future<List<DesignerService>> loadServices(String designerId) async {
    await fakeDelay();
    if (simulateError) throw Exception('Mock error');
    final d = MockBackend.designer(designerId);
    if (d == null) throw DesignerNotFoundException(designerId);
    return [
      for (final s in d.services)
        if (s.status == 'active') toService(s),
    ];
  }

  /// Service row (details filled from its kind) → domain model.
  static DesignerService toService(MockService row) {
    final s = MockBackend.serviceDetails(row);
    return DesignerService(
      id: s.id,
      title: s.title,
      price: s.price,
      priceMax: s.priceMax,
      turnaroundDays: s.days,
      imageUrl: s.imageUrl,
      description: s.description,
      about: s.about,
      iconKey: s.iconKey,
      photoUrls: s.photoUrls,
      badge: s.category.isEmpty ? null : s.category,
    );
  }

  static DesignerReel toReel(MockReel r) => DesignerReel(
    id: r.id,
    title: r.title,
    tag: r.tag,
    views: r.views,
    thumbnailUrl: r.thumbnailUrl,
    posterUrl: r.mediaUrl.isEmpty ? r.thumbnailUrl : r.mediaUrl,
    duration: Duration(seconds: r.seconds),
    postedAt: DateTime.now().subtract(Duration(days: r.daysAgo)),
    isPinned: MockBackend.pinnedReelIds.contains(r.id),
  );

  /// Backend row → domain model (what an API DTO mapper would do).
  static DesignerProfile toProfile(MockDesigner d) {
    final today = DateTime.now();
    DateTime? at(int? hour) => hour == null
        ? null
        : DateTime(today.year, today.month, today.day, hour);
    return DesignerProfile(
      id: d.id,
      name: d.name,
      handle: d.handle,
      isVerified: d.isVerified,
      rating: d.rating,
      reviewCount: d.reviewCount,
      distanceKm: MockBackend.distanceKm(d),
      area: d.area,
      bio: d.bio,
      tagline: d.tagline,
      bannerUrl: d.bannerUrl,
      logoUrl: d.avatarUrl,
      categories: d.categories,
      opensAt: at(d.opensHour),
      closesAt: at(d.closesHour),
      address: d.address,
      latitude: d.latitude,
      longitude: d.longitude,
      driveMinutes: MockBackend.driveMinutes(d),
      promoUrl: d.promoUrl,
      // Customers only see services the designer has published.
      services: [
        for (final s in d.services)
          if (s.status == 'active') toService(s),
      ],
      // One cover per collection; tapping opens that collection.
      portfolio: [
        for (final c in d.collections)
          if (c.photoUrls.isNotEmpty)
            PortfolioItem(
              id: '${d.id}-${c.id}',
              collectionId: c.id,
              title: c.title,
              imageUrl: c.photoUrls.first,
              photoCount: c.photoUrls.length,
            ),
      ],
      // Pinned reels first.
      reels: [
        for (final r in [
          ...d.reels.where((r) => MockBackend.pinnedReelIds.contains(r.id)),
          ...d.reels.where((r) => !MockBackend.pinnedReelIds.contains(r.id)),
        ])
          toReel(r),
      ],
      postCount: d.posts.length,
      followerCount: d.followerCount,
      owner: () {
        final o = MockBackend.ownerOf(d);
        return StoreOwner(
          name: o.name,
          role: o.role,
          photoUrl: o.photoUrl ?? d.avatarUrl,
          about: o.about ?? d.bio,
          experienceYears: o.experienceYears,
          languages: o.languages,
          skills: o.skills,
          specializations: o.specializations ?? d.categories,
          highlights: o.highlights,
        );
      }(),
      assistantPhone: MockBackend.assistantPhoneOf(d.id),
      // Exactly what the designer saved on Edit Profile, in form order.
      socialLinks: [
        for (final kind in SocialNetworkKind.values)
          if (MockBackend.linksOf(d.id)[kind.name] case final url?
              when url.trim().isNotEmpty)
            StoreSocialLink(network: kind, url: url.trim()),
      ],
    );
  }
}
