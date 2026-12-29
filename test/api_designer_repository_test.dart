import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flaunze/core/network/api_client.dart';
import 'package:flaunze/core/session/session.dart';
import 'package:flaunze/core/session/user_role.dart';
import 'package:flaunze/features/designer/content/data/api_content_repository.dart';
import 'package:flaunze/features/designer/portfolio/data/api_designer_portfolio_repository.dart';
import 'package:flaunze/features/designer/profile/data/api_designer_profile_repository.dart';
import 'package:flaunze/features/designer/profile/domain/designer_profile_repository.dart';
import 'package:flaunze/features/designer/services/data/api_designer_service_repository.dart';
import 'package:flaunze/features/designer/store_setup/data/api_designer_store.dart';
import 'package:flaunze/features/user/designer_profile/data/api_designer_repository.dart';
import 'package:flaunze/features/user/designer_profile/domain/designer_repository.dart';
import 'package:flaunze/features/user/portfolio/data/api_portfolio_repository.dart';

/// A server like the README: the designer's own store after publishing.
ApiClient _server() => ApiClient(
  baseUrl: 'https://api.test',
  client: MockClient((r) async {
    http.Response json(Object b, [int s = 200]) => http.Response(
      jsonEncode(b),
      s,
      headers: {'content-type': 'application/json'},
    );
    switch (r.url.path) {
      case '/api/designer/store':
        return json({
          'store': {
            'basicInfo': {
              'businessName': 'Rohit Verma Couture',
              'category': 'Bridal Wear',
              'yearsOfExperience': 8,
              'tagline': 'Handcrafted bridal',
              'studioAddress': '404 Fashion Boulevard, Mumbai',
            },
            'services': [
              {
                'id': 1,
                'title': 'Bridal Lehenga',
                'description': 'Hand embroidered',
                'price': '45000.00',
                'deliveryTime': '15 days',
                'images': [
                  {'imageId': 'a.webp', 'url': '/api/x/a.webp'},
                ],
              },
            ],
            'portfolio': [
              {
                'id': 7,
                'category': 'Lehengas',
                'images': [
                  {'imageId': 'p.webp', 'url': '/api/x/p.webp'},
                  {'imageId': 'q.webp', 'url': '/api/x/q.webp'},
                  {'imageId': 'r.webp', 'url': '/api/x/r.webp'},
                ],
              },
            ],
          },
        });
      case '/api/designer/profile':
        return json({
          'profile': {
            'fullName': 'Rohit Verma',
            'displayName': 'Rohit Verma Couture',
            'profession': 'Master Couturier',
            'bio': 'Zardozi and silk.',
          },
        });
      case '/api/designer/store/posts':
        return json({
          'posts': [
            {'id': 1, 'caption': 'New'},
          ],
        });
      case '/api/stores/15/social':
        return json({'designerId': 15, 'followerCount': 128});
    }
    return json({'message': 'Route not found'}, 404);
  }),
);

ApiDesignerRepository _repo() {
  final api = _server();
  final store = ApiDesignerStore(api);
  return ApiDesignerRepository(
    store: store,
    profile: ApiDesignerProfileRepository(api, store: store),
    services: ApiDesignerServiceRepository(store),
    portfolio: ApiDesignerPortfolioRepository(store),
    content: ApiContentRepository(store),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Session.signIn(
      const SignedInUser(
        id: '15',
        role: UserRole.designer,
        fullName: 'Rohit Verma',
        email: 'rohitcouture@gmail.com',
        city: 'Mumbai',
        designerId: '15',
      ),
    );
  });
  tearDown(Session.signOut);

  test(
    'the published store opens from the server, not "no longer available"',
    () async {
      final p = await _repo().loadProfile('15');
      expect(p.name, 'Rohit Verma Couture');
      expect(p.tagline, 'Handcrafted bridal');
      expect(p.address, '404 Fashion Boulevard, Mumbai');
      expect(p.categories, ['Bridal Wear']);
      expect(p.bio, 'Zardozi and silk.');
      expect(p.services.single.title, 'Bridal Lehenga');
      expect(p.services.single.price, 45000);
      // One tile per category (cover = first photo), linked to it.
      expect(p.portfolio.single.title, 'Lehengas');
      expect(p.portfolio.single.collectionId, '7');
      expect(p.portfolio.single.imageUrl, '/api/x/p.webp');
      expect(p.postCount, 1);
      expect(p.followerCount, 128);
      expect(p.owner!.experienceYears, 8);
    },
  );

  test('a Collection category opens with all its photos', () async {
    final api = _server();
    final repo = ApiPortfolioRepository(
      api,
      ApiDesignerPortfolioRepository(ApiDesignerStore(api)),
    );
    final c = await repo.loadCollection('15', '7');
    expect(c.title, 'Lehengas');
    expect(c.photoUrls, ['/api/x/p.webp', '/api/x/q.webp', '/api/x/r.webp']);
    // Another store with no public route yet: no categories, not an error.
    expect(await repo.loadCollections('99'), isEmpty);
  });

  test('another store without a public endpoint is "not found"', () async {
    await expectLater(
      _repo().loadProfile('99'),
      throwsA(isA<DesignerNotFoundException>()),
    );
  });

  test(
    'About Me maps initial store yearsOfExperience and saved expertise appears on own store',
    () async {
      final api = _server();
      final store = ApiDesignerStore(api);
      final profileRepo = ApiDesignerProfileRepository(api, store: store);
      final storeRepo = ApiDesignerRepository(
        store: store,
        profile: profileRepo,
        services: ApiDesignerServiceRepository(store),
        portfolio: ApiDesignerPortfolioRepository(store),
        content: ApiContentRepository(store),
      );

      // Initial stage filled yearsOfExperience: 8; About Me inherits it.
      final initial = await profileRepo.loadExpertise();
      expect(initial.experienceYears, 8);
      expect(initial.about, 'Zardozi and silk.');

      // Saving Skills alone still keeps initial store experienceYears until updated.
      await profileRepo.saveExpertise(
        initial.copyWith(experienceYears: 0, skills: ['Hand embroidery']),
      );
      final afterSkillsOnly = await profileRepo.loadExpertise();
      expect(afterSkillsOnly.experienceYears, 8);
      expect(afterSkillsOnly.skills, ['Hand embroidery']);

      // Saving updated About Me & Skills surfaces directly on the designer store.
      await profileRepo.saveExpertise(
        const DesignerExpertise(
          about: 'Updated studio story with two decades of bespoke work.',
          experienceYears: 12,
          languages: ['English', 'Hindi'],
          skills: ['Zardozi', 'Aari work'],
          specializations: ['Bridal Lehengas'],
          awards: 'Vogue India, FDCI Showcase',
        ),
      );

      final loadedStore = await storeRepo.loadProfile('15');
      final owner = loadedStore.owner!;
      expect(owner.about, 'Updated studio story with two decades of bespoke work.');
      expect(owner.experienceYears, 12);
      expect(owner.languages, ['English', 'Hindi']);
      expect(owner.skills, ['Zardozi', 'Aari work']);
      expect(owner.specializations, ['Bridal Lehengas']);
      expect(owner.highlights, ['Vogue India', 'FDCI Showcase']);
    },
  );
}
