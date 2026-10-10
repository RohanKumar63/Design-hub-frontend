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
    return [for (final s in d.services) toService(s)];
  }

  /// Service row (details filled from its kind) → domain model.
  static DesignerService toService(MockService row) {
    final s = MockBackend.serviceDetails(row);
    return DesignerService(
      id: s.id,
      title: s.title,
      price: s.price,
      turnaroundDays: s.days,
      imageUrl: s.imageUrl,
      description: s.description,
      about: s.about,
      iconKey: s.iconKey,
      photoUrls: s.photoUrls,
    );
  }

  /// Backend row → domain model (what an API DTO mapper would do).
  static DesignerProfile toProfile(MockDesigner d) {
    final today = DateTime.now();
    DateTime? at(int? hour) => hour == null
        ? null
        : DateTime(today.year, today.month, today.day, hour);
    return DesignerProfile(
      id: d.id,
      name: d.name,
      isVerified: d.isVerified,
      rating: d.rating,
      reviewCount: d.reviewCount,
      distanceKm: d.distanceKm,
      area: d.area,
      bio: d.bio,
      bannerUrl: d.bannerUrl,
      logoUrl: d.avatarUrl,
      categories: d.categories,
      opensAt: at(d.opensHour),
      closesAt: at(d.closesHour),
      address: d.address,
      driveMinutes: d.driveMinutes,
      promoUrl: d.promoUrl,
      services: [for (final s in d.services) toService(s)],
      // One cover per collection; tapping opens that collection.
      portfolio: [
        for (final c in d.collections)
          if (c.photoUrls.isNotEmpty)
            PortfolioItem(
              id: '${d.id}-${c.id}',
              collectionId: c.id,
              title: c.title,
              imageUrl: c.photoUrls.first,
            ),
      ],
      reels: [
        for (final r in d.reels)
          DesignerReel(
            id: r.id,
            title: r.title,
            tag: r.tag,
            views: r.views,
            thumbnailUrl: r.thumbnailUrl,
          ),
      ],
    );
  }
}
