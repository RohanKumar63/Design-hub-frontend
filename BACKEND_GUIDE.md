# Connecting the backend

How the DesignHub app gets its data today, and how to switch it from the bundled mock data to a real API. It is for whoever builds the API and whoever wires it into the app.

**The short version:** no screen talks to a server or to the mock data directly. Every screen asks a *repository interface* for data. Today each interface has a `Mock…Repository` behind it. To connect the backend, write an `Api…Repository` that implements the same interface and register it in one file ([lib/app/di/services.dart](lib/app/di/services.dart)). No screen code changes.

---

## 1. How data flows

```
Screen ──asks──▶ Services.instance.designers ──is a──▶ DesignerRepository (interface)
                                                        ├─ MockDesignerRepository   (today)
                                                        └─ ApiDesignerRepository    (to write)
```

| Piece | Where | What it does |
|---|---|---|
| Domain models | `lib/features/<side>/<feature>/domain/*.dart` | Plain Dart classes the screens show (`DesignerProfile`, `Booking`, …). The API's JSON is converted into these. |
| Repository interface | same `domain/` folder | The list of calls a feature needs, e.g. `Future<DesignerProfile> loadProfile(String id)`. This is the contract the backend must satisfy. |
| Mock repository | `lib/features/.../data/mock_*.dart` | Builds the models from the shared mock database [lib/core/mock/mock_backend.dart](lib/core/mock/mock_backend.dart). Adds a fake delay and can simulate errors and empty data. |
| Composition root | [lib/app/di/services.dart](lib/app/di/services.dart) | The **only** place that chooses mock or API. `Services.mock()` builds every mock; `Services.api()` will build the API versions. |
| Config | [lib/core/config/api_config.dart](lib/core/config/api_config.dart) | Server URLs and the mock on/off switch, read from `--dart-define`. |

Because one id means the same designer everywhere in the mock, the mock behaves like a single shared database. The real backend has to keep that promise too: a designer id from a Home card must open the same store, posts, reels and services.

---

## 2. Switching a build to the backend

All settings are `--dart-define` flags, so dev, staging and production builds need no code changes.

| Flag | Default | Meaning |
|---|---|---|
| `USE_MOCK` (or `USE_MOCK_DATA`) | `true` | `false` makes the app use `Services.api()`. |
| `API_BASE_URL` | empty | Root of the REST API, e.g. `https://api.designhub.app/v1`. |
| `MEDIA_BASE_URL` | empty | Prefix for media paths the API returns without a host (see §6). |
| `MOCK_SCENARIO` | `normal` | Mock only: `slow`, `empty` or `error`, to see loading, empty and error states. |

```bash
# Mock data (default)
flutter run

# Real backend
flutter run --dart-define=USE_MOCK=false \
            --dart-define=API_BASE_URL=https://api.designhub.app/v1 \
            --dart-define=MEDIA_BASE_URL=https://cdn.designhub.app
```

**Current state:** `Services.api()` exists but no API repository is written yet, so it prints a warning and falls back to mock data. The mock-only "Test account (tap to fill)" box on the login screens disappears automatically when `USE_MOCK=false`.

---

## 3. Steps to connect

### Step 1: add an HTTP client and secure storage

`pubspec.yaml` has no HTTP package yet. Add one (the examples use `http`; `dio` works the same way) and secure storage for the login token:

```yaml
dependencies:
  http: ^1.2.0
  flutter_secure_storage: ^9.2.0
```

### Step 2: one shared API client

Create `lib/core/network/api_client.dart`. It adds the base URL and the auth token, sends and reads JSON, and turns failures into one `ApiException`, so every repository behaves the same.

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../session/session.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);
  final int statusCode;
  final String message; // safe to show to the user
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client}) : _http = client ?? http.Client();
  final http.Client _http;

  Uri _uri(String path, [Map<String, dynamic>? query]) => Uri.parse(
    '${ApiConfig.baseUrl}$path',
  ).replace(queryParameters: query?.map((k, v) => MapEntry(k, '$v')));

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (Session.token != null) 'Authorization': 'Bearer ${Session.token}',
  };

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async =>
      _decode(await _http.get(_uri(path, query), headers: _headers));

  Future<dynamic> post(String path, [Object? body]) async => _decode(
    await _http.post(_uri(path), headers: _headers, body: jsonEncode(body)),
  );

  Future<dynamic> put(String path, [Object? body]) async => _decode(
    await _http.put(_uri(path), headers: _headers, body: jsonEncode(body)),
  );

  Future<dynamic> delete(String path) async =>
      _decode(await _http.delete(_uri(path), headers: _headers));

  dynamic _decode(http.Response r) {
    final body = r.body.isEmpty ? null : jsonDecode(r.body);
    if (r.statusCode >= 200 && r.statusCode < 300) return body;
    if (r.statusCode == 401) Session.signOut(); // token expired → login
    final message = body is Map && body['message'] is String
        ? body['message'] as String
        : 'Something went wrong. Please try again.';
    throw ApiException(r.statusCode, message);
  }
}
```

`Session.token` does not exist yet; adding it is Step 4.

### Step 3: write the API repository

Example for the store page. Put it next to the mock: `lib/features/user/designer_profile/data/api_designer_repository.dart`.

```dart
class ApiDesignerRepository implements DesignerRepository {
  const ApiDesignerRepository(this._api);
  final ApiClient _api;

  @override
  Future<DesignerProfile> loadProfile(String id) async {
    try {
      final json = await _api.get('/designers/$id') as Map<String, dynamic>;
      return DesignerProfileDto.fromJson(json); // JSON → domain model
    } on ApiException catch (e) {
      if (e.statusCode == 404) throw DesignerNotFoundException(id);
      rethrow;
    }
  }

  @override
  Future<List<DesignerService>> loadServices(String designerId) async {
    final list = await _api.get('/designers/$designerId/services') as List;
    return [for (final j in list) DesignerServiceDto.fromJson(j)];
  }
}
```

Rules that keep screens working unchanged:

- **Return the same domain models.** Put JSON parsing in a separate DTO or `fromJson` in the `data/` folder, not in the domain model.
- **Throw the exceptions the screens already catch** (§7). For example, the store page shows "This designer is no longer available." only for `DesignerNotFoundException`.
- **Keep the mock.** Tests and offline demos keep using it.

### Step 4: keep the login token

[lib/core/session/session.dart](lib/core/session/session.dart) has a `TODO(backend)` for this.

1. Add a `token` field to `Session`, set it in `signIn`, and clear it in `signOut`.
2. Also save it in `flutter_secure_storage`, so the user stays logged in after restarting the app. On app start, read it back and load the user (e.g. `GET /me`).
3. On logout, also revoke the token on the server. There are `TODO(backend)` notes in `profile_screen.dart` and `my_profile_screen.dart`.

### Step 5: register it in `Services.api()`

In [lib/app/di/services.dart](lib/app/di/services.dart), replace the fallback with real repositories one by one. Anything not built yet can stay mock:

```dart
factory Services.api() {
  final api = ApiClient();
  final follows = ApiFollowRepository(api);
  return Services(
    designers: ApiDesignerRepository(api),
    discovery: ApiDiscoveryRepository(api),
    auth: ApiAuthRepository(api),
    // …not built yet → still mock
    feed: MockFeedRepository(follows: follows),
    follows: follows,
    // …
  );
}
```

Build with `USE_MOCK=false` and open the screen. The screen does not change; only where the data comes from does.

---

## 4. What the backend needs to provide

Each row is one method of a repository interface. **Paths are suggestions**: the app only depends on the interface, so use any paths you like. Paths marked ✓ are already named in the code comments. "Me" means the signed-in user or designer, identified by the token.

### Sign-in (both sides): `AuthRepository`, `DesignerAuthRepository`

| Method | Suggested endpoint | Notes |
|---|---|---|
| `login(email, password, role)` | `POST /auth/login` | Returns the token + user (`SignedInUser`: id, role, name, email, city, country, avatar, designerId). Wrong password → `AuthException('message')`. |
| `registerUser(fullName, email, password)` | `POST /auth/register` | Customer sign-up. |
| `requestPasswordReset(email)` | `POST /auth/password/forgot` | Sends the OTP. |
| `verifyOtp(email, otp)` | `POST /auth/password/verify` | |
| `resetPassword(email, otp, newPassword)` | `POST /auth/password/reset` | |
| `DesignerAuthRepository.register(registration)` | `POST /designer/register` | Designer sign-up with documents. |
| `loadVerificationStatus()` | `GET /designer/verification` | Pending / approved / rejected. |

### Customer side

| Repository → method | Suggested endpoint | Notes |
|---|---|---|
| `DiscoveryRepository.loadHomeFeed(city)` | `GET /home?city=` | Hero, style categories, nearby + top designers, stores. |
| `loadSearchSuggestions(query, city)` | `GET /search/suggestions?q=&city=` | |
| `loadFilterOptions()` | `GET /search/filters` | Distances, categories, budget range. |
| `searchDesigners(query, city, sort, filters)` | `GET /designers?q=&city=&sort=&…` | |
| `DesignerRepository.loadProfile(id)` | `GET /designers/{id}` | Whole store page: header, hours, address, owner ("About the Designer"), social links, services, portfolio covers, reels. Unknown id → 404. |
| `loadServices(designerId)` | `GET /designers/{id}/services` ✓ | Active services only. |
| `PortfolioRepository.loadCollections / loadCollection` | `GET /designers/{id}/portfolio`, `…/portfolio/{collectionId}` | |
| `AvailabilityRepository.loadSlots(designerId, date)` | `GET /designers/{id}/slots?date=` | Free time slots on that day. |
| `BookingRepository.loadBookings / loadBooking(id)` | `GET /me/bookings`, `GET /me/bookings/{id}` | |
| `FeedRepository.loadFeed(filter)` | `GET /feed?filter=` | Followed designers + posts (`FeedPage`). Not paged yet; add a cursor like `ReelPage.nextCursor` when the feed grows. |
| `loadDesignerPosts(designerId)` | `GET /designers/{id}/posts` ✓ | |
| `setLiked / setSaved / reportPost` | `PUT/DELETE /posts/{id}/like`, `…/save`, `POST /posts/{id}/report` | |
| `ReelRepository.loadReels(scope, startReelId, cursor)` | `GET /reels` ✓, `GET /designers/{id}/reels` ✓, `GET /me/reels` ✓ | Paged. |
| `setLiked / report / delete` (reels) | `PUT/DELETE /reels/{id}/like`, `POST /reels/{id}/report`, `DELETE /reels/{id}` | |
| `FollowRepository.loadFollowing / setFollowing` | `GET /me/following`, `PUT/DELETE /designers/{id}/follow` | |
| `ProfileRepository.loadProfile()` | `GET /me/profile` | Profile tab (wallet, wishlist, bookings counts). |
| `UserAccountRepository` (details, cities, location, addresses, notifications, help, feedback, password, sessions, privacy, data export, delete account) | `GET/PUT /me`, `GET /cities`, `GET/PUT /me/location`, `/me/addresses…`, `/me/notification-settings`, `GET /help`, `POST /feedback`, `PUT /me/password`, `GET/DELETE /me/sessions…`, `GET/PUT /me/privacy`, `POST /me/export`, `DELETE /me` | See [lib/features/user/account/domain/user_account.dart](lib/features/user/account/domain/user_account.dart) for every field. Errors → `AccountException('message')`. |

### Designer side

| Repository → method | Suggested endpoint | Notes |
|---|---|---|
| `DesignerAccountRepository.loadAccount()` | `GET /designer/me` | Gives the store id the designer pages use. |
| `DesignerDashboardRepository.loadDashboard()` | `GET /designer/dashboard` | Banner, stats, upcoming bookings. |
| `DesignerProfileRepository.loadProfile / saveProfile` | `GET/PUT /designer/profile` | Name, contact, bio, **website + social links (YouTube, Facebook, Pinterest, Other)**, avatar and banner photos. The customer store page shows exactly these links. Errors → `ProfileException`. |
| `loadExpertise / saveExpertise / loadSkillOptions` | `GET/PUT /designer/expertise`, `GET /catalog/skills` | About me, experience, languages, skills: shown under "About the Designer". |
| `DesignerServiceRepository` (list, get, create, update, activate, delete, categories) | `/designer/services…` | Missing id → `ServiceNotFoundException`. |
| `DesignerPortfolioRepository` (categories, images) | `/designer/portfolio…` | Duplicate name → `DuplicateCategoryException`; missing → `PortfolioCategoryNotFoundException`. |
| `ContentRepository` (posts + reels: list, get, create, update, delete, pin, editor options) | `/designer/posts…`, `/designer/reels…` | Missing → `ContentNotFoundException`. |
| `DesignerBookingRepository` (list, stats, one, notes, client) | `/designer/bookings…`, `/designer/clients/{name}` | |
| `DesignerAvailabilityRepository` (weekly hours, blocked dates) | `GET/PUT /designer/availability`, `/designer/availability/blocks…` | Feeds the customer's time slots. |
| `StoreLocationRepository.load / save / detect` | `GET/PUT /designer/store/location` ✓ | Errors → `StoreLocationException`. |
| `StoreSetupRepository.publish(draft)` | `POST /designer/store` | First-time store setup. |
| `DesignerNotificationRepository` (list, mark read, mark all) | `GET /designer/notifications`, `PUT …/{id}/read`, `PUT …/read-all` | |
| `DesignerInsightsRepository` | `GET /designer/analytics` ✓, `GET /designer/content/{id}/insights` ✓ | |
| `DesignerReviewsRepository.loadReviews()` | `GET /designer/reviews` ✓ | |
| `AccountSettingsRepository` (notification settings, password, deactivate, delete, data export) | `/designer/settings…` | Errors → `AccountException`. |
| `SupportRepository` (topics, articles, feedback) | `GET /support`, `GET /support/articles…`, `POST …/feedback` | |
| `DesignerCatalogRepository` (categories, experience ranges, delivery times, professions) | `GET /catalog/…` | Admin-managed pick lists. |

### Shared / admin content

| Repository → method | Suggested endpoint | Notes |
|---|---|---|
| `LegalRepository.load(doc)` | `GET /legal/{slug}` ✓ | Terms, privacy policy. |
| `BannerRepository.loadBanners()` | `GET /banners` | Map of banner slot → image URL, so marketing can swap banners without an app update. |

---

## 5. Things the backend work must add (not in the interfaces yet)

These are marked `TODO` in the code. Each needs a new repository method, and an endpoint, before it is real:

| Feature | Today | Needs |
|---|---|---|
| **Create a booking** | Book Appointment goes straight to "Appointment Confirmed"; nothing is saved (`book_appointment_screen.dart`). | `BookingRepository.createBooking(request)` → `POST /bookings`, called before showing the confirmation. |
| **Wishlist / favourites** | Hearts on cards and the store page only change on screen. | A favourites repository: `GET /me/favourites`, `PUT/DELETE /designers/{id}/favourite`. |
| **Unread notification count** (user bell) | A fixed number in `Session`. | `GET /me/notifications/unread-count`, or include it in `GET /me`. |
| **Profile setup** (gender, interests after sign-up) | Not saved (`profile_setup_screen.dart`). | `PUT /me/profile-setup`. |
| **Logout** | Only clears the app. | `POST /auth/logout` to revoke the token. |
| **Share links** | Placeholder domain (`share_launcher.dart`). | The real web domain and deep links. |
| **Reel length** | Set by the app (`reel_editor_screen.dart`). | The server reports the real duration after upload. |
| **Designer booking search** | Searches the loaded list on the phone. | Server-side search once the list is paged. |

---

## 6. Images, videos and uploads

- **Showing media:** every picture goes through `AppImage` ([lib/core/widgets/app_image.dart](lib/core/widgets/app_image.dart)), which caches it. The API can return:
  - full URLs (`https://cdn…/photo.jpg`), used as they are; or
  - paths without a host (`/uploads/reels/12.jpg`), prefixed with `MEDIA_BASE_URL`.

  Reel videos are played from the URL in the reel model.
- **Uploading:** pickers give the app raw bytes (`PickedImage { name, bytes }` in `lib/core/media/media_picker.dart`; `DraftMedia` in the portfolio and content editors). Upload them as `multipart/form-data`, either inside the save call (e.g. `saveProfile(newAvatar: …)`) or through a separate `POST /uploads` that returns a URL. The repository returns the saved model with the new URLs, and the screen shows those.
- **Fixed design artwork** (logo, login and welcome pictures, role cards) is bundled in the app and never comes from the backend. Only the slots in `BannerSlot` (`lib/core/content/app_banners.dart`) are meant to be changed by the admin.

---

## 7. Errors

Screens already show these exceptions' `message` to the user, so the API repositories should throw them with friendly text from the server:

| Exception | Thrown by | Shown where |
|---|---|---|
| `AuthException` | `AuthRepository` | Under the login / sign-up / reset forms. |
| `AccountException` | `UserAccountRepository`, `AccountSettingsRepository` | Account and settings pages. |
| `ProfileException` | `DesignerProfileRepository` | Edit Profile, About Me. |
| `DesignerNotFoundException` | `DesignerRepository` | Store page: "no longer available". |
| `ServiceNotFoundException`, `ContentNotFoundException`, `PortfolioCategoryNotFoundException`, `DuplicateCategoryException` | Designer repositories | Their editors. |
| `StoreLocationException`, `LocationException` | Store location, device location | Location pages. |

For anything else, such as no internet or a server error, just throw. Every list and page uses `FutureBuilder` and shows its own "Something went wrong" + Retry state.

---

## 8. Testing

- **Tests never call the backend.** They use `Services.instance = Services.mock()`, or pass a repository straight to the screen (most screens take an optional `repository:` parameter). Keep the mocks when the API is added.
- **Try every state without a server:** `--dart-define=MOCK_SCENARIO=error`, `empty` or `slow`.
- **When an API repository is done:** build with `USE_MOCK=false`, open the screens that use it, and check the loading, error (turn off the network) and empty states.
- **Optional:** write a test for each `fromJson` mapper with a sample of the real API response, so a field rename on the server is caught early.

---

## 9. Checklist

1. Add `http` (or `dio`) and `flutter_secure_storage` to `pubspec.yaml`.
2. Create `lib/core/network/api_client.dart` (base URL, token, JSON, `ApiException`).
3. Add the token to `Session` and secure storage; revoke it on logout.
4. For each feature: write `Api…Repository` + its JSON mapper, throwing the exceptions in §7.
5. Register each in `Services.api()`; leave unfinished ones on mock.
6. Add the missing pieces in §5 (create booking first).
7. Build with `--dart-define=USE_MOCK=false --dart-define=API_BASE_URL=… --dart-define=MEDIA_BASE_URL=…`.
8. Keep `flutter test` on the mocks.
