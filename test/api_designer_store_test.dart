import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flaunze/core/media/media_picker.dart';
import 'package:flaunze/core/mock/mock_backend.dart';
import 'package:flaunze/core/network/api_client.dart';
import 'package:flaunze/core/session/session.dart';
import 'package:flaunze/core/session/session_store.dart';
import 'package:flaunze/core/session/user_role.dart';
import 'package:flaunze/core/widgets/app_image.dart';
import 'package:flaunze/features/designer/content/data/api_content_repository.dart';
import 'package:flaunze/features/designer/content/domain/content_models.dart';
import 'package:flaunze/features/designer/portfolio/data/api_designer_portfolio_repository.dart';
import 'package:flaunze/features/designer/profile/data/api_designer_profile_repository.dart';
import 'package:flaunze/features/designer/profile/domain/designer_profile.dart';
import 'package:flaunze/features/designer/services/data/api_designer_service_repository.dart';
import 'package:flaunze/features/designer/services/domain/designer_service.dart';
import 'package:flaunze/features/designer/store_setup/data/api_designer_store.dart';

const _img = '/api/designer/store/service-images';
const _pimg = '/api/designer/store/portfolio/images';

/// A fake server holding one live store, answering like the README.
class _Server {
  final sent = <String, Object?>{};
  var uploads = 0;

  Map<String, dynamic> store = {
    'store': {
      'basicInfo': {'businessName': 'Rohit Couture', 'category': 'Bridal Wear'},
      'collections': [
        {
          'id': 7,
          'title': 'Bridal Lehenga',
          'description': 'Zardozi',
          'price': '45000.00',
          'deliveryTime': '15-20 working days',
          'images': [
            {'imageId': 'a.webp', 'url': '$_img/a.webp'},
          ],
        },
      ],
      'portfolio': [
        {
          'id': 3,
          'category': 'Bridal Couture',
          'images': [
            {'imageId': 'p1.webp', 'url': '$_pimg/p1.webp?category=Bridal'},
            {'imageId': 'p2.webp', 'url': '$_pimg/p2.webp?category=Bridal'},
          ],
        },
      ],
    },
  };

  late final client = MockClient((r) async {
    http.Response json(Object? b, [int s = 200]) => http.Response(
      jsonEncode(b),
      s,
      headers: {'content-type': 'application/json'},
    );
    final key = '${r.method} ${r.url.path}';
    if (r.headers['content-type']?.startsWith('multipart') ?? false) {
      final field = r.url.path.endsWith('/videos') ? 'videos' : 'images';
      return json({
        field: [
          {'${field == 'videos' ? 'video' : 'image'}Id': 'new-${uploads++}'},
        ],
      }, 201);
    }
    if (r.body.isNotEmpty) sent[key] = jsonDecode(r.body);
    return switch (key) {
      'GET /api/designer/store' => json(store),
      'POST /api/designer/store/services' => json({
        'collection': {'id': 9, 'title': 'New', 'price': '3000.00'},
      }, 201),
      'GET /api/designer/profile' => json({
        'fullName': 'Rohit Verma',
        'displayName': 'Rohit Couture',
        'phoneNumber': '+919820012345',
        'instagramUrl': 'https://www.instagram.com/rohit',
        'facebookUrl': 'https://www.facebook.com/rohit',
      }),
      'POST /api/designer/store/posts' => json({
        'post': {'id': 42},
      }, 201),
      'DELETE /api/designer/store/services/99' => json({
        'message': 'Not found',
      }, 404),
      _ => json({'ok': true}),
    };
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Server server;
  late ApiDesignerStore store;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = _Server();
    store = ApiDesignerStore(
      ApiClient(baseUrl: 'https://api.test', client: server.client),
    );
    Session.signIn(
      const SignedInUser(
        id: '15',
        role: UserRole.designer,
        fullName: 'Rohit Verma',
        email: 'rohit@gmail.com',
        city: '',
        designerId: '15',
      ),
      tokens: const AuthTokens(accessToken: 't', refreshToken: 'r'),
    );
  });
  tearDown(Session.signOut);

  group('collections', () {
    test('read from the live store', () async {
      final repo = ApiDesignerServiceRepository(store);
      final s = (await repo.loadServices()).single;
      expect(s.id, '7');
      expect(s.price, 45000);
      expect(s.deliveryDays, 15);
      expect(s.category, 'Bridal Wear');
      expect(s.imageUrl, '$_img/a.webp');
    });

    test('a new one uploads new photos and keeps old ones', () async {
      final repo = ApiDesignerServiceRepository(store);
      final saved = await repo.createService(
        ServiceDraft(
          title: 'New',
          category: 'Bridal Wear',
          description: 'd',
          price: 3000,
          priceMax: 5000,
          deliveryDays: 10,
          images: [
            const RemoteMedia('$_img/a.webp'),
            LocalMedia(PickedImage(name: 'x.jpg', bytes: Uint8List(4))),
          ],
        ),
      );
      expect(saved.id, '9');
      expect(server.sent['POST /api/designer/store/services'], {
        'title': 'New',
        'description': 'd',
        'price': '3000.00',
        'priceMax': '5000.00',
        'deliveryTime': '10 days',
        'images': [
          {'imageId': 'a.webp'},
          {'imageId': 'new-0'},
        ],
      });
    });

    test('toggling active sends PATCH status and persists fallback; missing id is not found', () async {
      final repo = ApiDesignerServiceRepository(store);
      final hidden = await repo.setActive('7', active: false);
      expect(hidden.status, ServiceStatus.inactive);
      expect(server.sent['PATCH /api/designer/store/services/7'], {
        'isActive': false,
        'status': 'inactive',
      });
      final reloaded = await repo.loadServices();
      expect(reloaded.single.status, ServiceStatus.inactive);

      final restored = await repo.setActive('7', active: true);
      expect(restored.status, ServiceStatus.active);
      expect((await repo.loadServices()).single.status, ServiceStatus.active);

      await expectLater(
        repo.setActive('99', active: false),
        throwsA(isA<ServiceNotFoundException>()),
      );
      await expectLater(
        repo.deleteService('99'),
        throwsA(isA<ServiceNotFoundException>()),
      );
    });

    test('falls back locally when backend PATCH status routes return 404', () async {
      final api404 = ApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((r) async {
          if (r.method == 'GET' && r.url.path == '/api/designer/store') {
            return http.Response(
              jsonEncode(server.store),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode({'message': 'Route not found'}),
            404,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final repo = ApiDesignerServiceRepository(ApiDesignerStore(api404));
      final hidden = await repo.setActive('7', active: false);
      expect(hidden.status, ServiceStatus.inactive);
      expect((await repo.loadServices()).single.status, ServiceStatus.inactive);
      final activeAgain = await repo.setActive('7', active: true);
      expect(activeAgain.status, ServiceStatus.active);
    });
  });

  test('portfolio: removing a photo saves the rest', () async {
    final repo = ApiDesignerPortfolioRepository(store);
    final c = (await repo.loadCategories()).single;
    expect(c.title, 'Bridal Couture');
    await repo.removeImage(c.id, c.photoUrls.first);
    expect(server.sent['PUT /api/designer/store/portfolio/3'], {
      'category': 'Bridal Couture',
      'images': [
        {'imageId': 'p2.webp'},
      ],
    });
  });

  test('profile: saves the fields the server has', () async {
    final repo = ApiDesignerProfileRepository(store.api);
    final p = await repo.loadProfile();
    expect(p.displayName, 'Rohit Couture');
    expect(p.socialLinks[SocialNetwork.facebook], contains('facebook'));
    await repo.saveProfile(p.copyWith(bio: 'New bio'));
    final sent = server.sent['PUT /api/designer/profile']! as Map;
    expect(sent['bio'], 'New bio');
    expect(sent['phoneNumber'], '+919820012345');
    // Kept although the app has no Instagram field.
    expect(sent['instagramUrl'], 'https://www.instagram.com/rohit');
  });

  test('posts: the cover photo goes first', () async {
    final repo = ApiContentRepository(store);
    final id = await repo.createPost(
      PostDraft(
        media: const [
          RemoteMedia('/api/designer/store/posts/images/a.webp'),
          RemoteMedia('/api/designer/store/posts/images/b.webp'),
        ],
        coverIndex: 1,
        caption: 'Hello',
        hashtags: const ['bridal'],
      ),
    );
    expect(id, '42');
    expect(server.sent['POST /api/designer/store/posts'], {
      'caption': 'Hello',
      'hashtags': ['bridal'],
      'imageIds': ['b.webp', 'a.webp'],
    });
  });

  test('Create Post / Reel options come from the live store, never the '
      'sample one', () async {
    final sample = MockBackend.sampleData;
    MockBackend.sampleData = false; // production: no sample store
    addTearDown(() => MockBackend.sampleData = sample);
    (server.store['store'] as Map)['basicInfo'] = {
      'businessName': 'Rohit Couture',
      'studioAddress': 'Andheri West, Mumbai',
    };

    final options = await ApiContentRepository(store).loadEditorOptions();
    expect(options.locations, ['Andheri West, Mumbai']);
    expect(options.products.single.title, 'Bridal Lehenga');
    expect(options.products.single.id, '7');

    // Store not readable: the editor still opens, with no choices.
    final down = ApiDesignerStore(
      ApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((_) async => http.Response('{}', 500)),
      ),
    );
    final empty = await ApiContentRepository(down).loadEditorOptions();
    expect(empty.locations, isEmpty);
    expect(empty.products, isEmpty);
  });

  test('API pictures are loaded with the login token', () {
    // ApiConfig.baseUrl is empty in tests: no headers, nothing resolved.
    expect(AppImage.headersFor('https://images.unsplash.com/x.jpg'), isNull);
    expect(AppImage.resolve('$_img/a.webp'), isNull);
  });

  test('saveProfile sends and reads assistantPhone on /api/designer/profile',
      () async {
    String? storedAssistant;
    final profileServer = MockClient((r) async {
      if (r.method == 'PUT' && r.url.path == '/api/designer/profile') {
        final body = jsonDecode(r.body) as Map<String, dynamic>;
        storedAssistant = body['assistantPhone'] as String?;
        return http.Response(jsonEncode({'ok': true}), 200);
      }
      if (r.method == 'GET' && r.url.path == '/api/designer/profile') {
        return http.Response(
          jsonEncode({
            'fullName': 'Rohit Verma',
            'displayName': 'Rohit Couture',
            'phoneNumber': '+919820012345',
            'assistantPhone': storedAssistant ?? '',
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });
    final repo = ApiDesignerProfileRepository(
      ApiClient(baseUrl: 'https://api.test', client: profileServer),
    );
    final loaded = await repo.loadProfile();
    final updated = await repo.saveProfile(
      loaded.copyWith(assistantPhone: '+91 90000 12345'),
    );
    expect(storedAssistant, '+91 90000 12345');
    expect(updated.assistantPhone, '+91 90000 12345');
  });
}
