# Connecting the backend

How the Flaunze app gets its data today, and how to switch it from the bundled mock data to a real API. It is for whoever builds the API (the backend is Node.js; see §11) and whoever wires it into the app. §12 covers security: how to keep data from leaking.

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
| `API_BASE_URL` | empty | Server address **without** `/api` (the app's paths include it), e.g. `https://darkened-sagging-bristle.ngrok-free.dev`. |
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

**Current state:** see §2.1 below. The mock-only "Test account (tap to fill)" box on the login screens disappears automatically when `USE_MOCK=false`.

### 2.1 The Design Hub API (Node / Express, `/api/...`)

```bash
flutter run --dart-define=USE_MOCK=false             --dart-define=API_BASE_URL=https://darkened-sagging-bristle.ngrok-free.dev
```

The ngrok address changes whenever the tunnel restarts: pass the new one, never write it in code. Swagger: `<API_BASE_URL>/api-docs`; field details are in the backend README.

**Railway (production):**

```bash
flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=https://design-hub-backend-production.up.railway.app
```

- Use the **public** domain (`*.up.railway.app`, Railway → service → Settings → Networking). `design-hub-backend.railway.internal` is Railway's private network: phones cannot resolve it ("Could not connect to the server").
- **Fixed 2026-11-12:** `/api/*` used to answer 426 `{"message":"HTTPS is required"}` behind Railway's proxy (needs `app.set('trust proxy', 1)`). It now answers normally.

**Shared client:** `core/network/api_client.dart` (`Services.apiClient`).
- JSON in and out. Errors become `ApiException(status, message)`, using the server's `{ "message" }`.
- `Authorization: Bearer` comes from `Session`, plus the `ngrok-skip-browser-warning` header.
- The access token lasts 15 minutes. On a 401 the client calls `POST /api/auth/refresh` once and retries the call; a refused refresh signs the user out.
- The refresh token comes as an HttpOnly cookie. The phone has no cookie jar, so the client reads `Set-Cookie: refreshToken=…`, keeps it in secure storage and sends it back as a `Cookie` header.
- Logout calls `POST /api/auth/logout` (`Session.revokeHooks`).

**Connected (`Services.api()`):**

> **Admin panel status (checked 2026-11-12):** the admin panel (reliable-crostata-f49d6f.netlify.app) talks to the ngrok server, not Railway. Only **Designer categories** saves to the server (`/api/super-admin/categories`). Home slider, Designer slider, Tip card, Banners, **Explore by Style** and **Search filters** are stubs there ("isn't connected to the server yet"), so nothing the admin "uploads" in those reaches any server, and the app has nothing to show for them.

| App call | Endpoint | Notes |
|---|---|---|
| `AuthRepository.login` | `POST /api/auth/login`, `/designer/login` | Tokens go to `Session.stageTokens`; the screen's `Session.signIn` takes them. Customers also read their city from `GET /api/profile`. A pending designer sees the server's 403 review message. |
| `registerUser` / `resendSignupOtp` | `POST /api/auth/register` | There is no resend endpoint: resending registers again (new code and `registrationToken`). |
| `verifySignupOtp` | `POST /api/auth/verify-email` | It does not sign in, so the app logs in right after with the form's password (kept in memory only). |
| `DesignerAuthRepository.register` / `verifyEmail` / `resendCode` | `POST /api/auth/designer/register`, `/verify-email` | Designer sign-up now shows the email-code screen, then "under review". The body now includes `phoneNumber` (`"+91"` + 10 digits, required on the form); admin-only, never in public store answers. The live server refuses it (400 "Only designer signup fields are allowed", 2026-11-12): the app then sends the sign-up again without the phone, and if that is refused too, without `confirmPassword`, so the phone is not saved until the backend accepts `phoneNumber`. **Registration v2 (2026-11-14):** the body also sends `location` (required; the GPS place name from "Use my current location" on the new Location field, e.g. "Bandra West, Mumbai, Maharashtra 400050, India", or typed) and `latitude` / `longitude` (only while the field still shows the GPS place). `address` is the typed shop address. The form accepts `@gmail.com` emails only, matching the server. `latitude` / `longitude` are always sent: from GPS, else geocoded from the typed Location (`DeviceLocation.coordinatesOf`). `phoneNumber` is no longer sent (not in the server's body; kept on the phone for store setup). **Checked 2026-11-14:** the ngrok server still answers 400 "Only designer signup fields are allowed" to the documented body because it refuses `location` (the body without it reaches normal validation), so it is still running the old code. The app then retries without `latitude`/`longitude`, then without `location`, then without `confirmPassword`, so sign-up works on both. Restart the server with the new code to store the location. |
| `loadVerificationStatus` | — | No endpoint: always "under review". Approval shows when the designer logs in. |
| Designer login before approval | `POST /api/auth/designer/login` → **403** `{ message, approvalStatus }` | The app needs `approvalStatus` in the 403 body: any value other than `approved` / `rejected` (e.g. `pending`) opens the status page instead of an error; `rejected` shows `message` on the login form. Check Status on that page simply calls the login again. |
| After login: store set up? | `GET /api/auth/designer/me` → `user.setupRequired` / `user.setupCompleted` | `setupRequired: true` or `setupCompleted: false` → the app opens store setup (also from the dashboard). A 404 from `GET /api/designer/store` is read the same way. |
| Publish: `basicInfo.phoneNumber` | `POST /api/designer/setup/complete` | Please accept `phoneNumber` in `basicInfo` (admin-only). Until then the app retries without it when the server refuses that field, so the phone is not saved. |
| Designer dashboard | (none yet) | API mode shows only the store's own data; a `GET /api/designer/dashboard` with `upcomingBookings`, `bookingTrend`, `totalViews`, `followers` is needed to fill the rest. |
| `DiscoveryRepository.loadHomeFeed` (customer Home) | `GET /api/home?city=` (**404 on 2026-11-12**) | `ApiDiscoveryRepository`. Reads `heroSlides` (`{ id, eyebrow, title, subtitle, buttonLabel, imageUrl, styleId }`, admin `home-slides`), `nearbyDesigners`, `topDesigners`, `stores`. Active only, in order; never a designer's phone or GST. While it is 404: no designers and no slider (never sample slides). |
| Home slider (customer Home) | `GET /api/home-slides` (**works, 2026-11-14**) | `ApiDiscoveryRepository`, used when `/api/home` sends no `heroSlides`. `{ slides: [{ id, eyebrow, title, subtitle, buttonLabel, buttonOpens, categoryId, imageUrl, isActive, showSlide, position }] }`. The app shows slides with `isActive` and `showSlide` not false, by `position`. The button opens style `categoryId`; `buttonOpens: "Search (no style)"` (or an unknown style) opens search. Route error → no slider. |
| Nearby stores (Home → Designers Near You, Search) | `GET /api/stores/nearby?latitude=&longitude=&radiusKm=&search=&limit=` (**works, 2026-11-14**) | `ApiDiscoveryRepository.loadNearby`. Position: the customer's GPS when on live location, else the chosen city's centre (geocoded on the phone). Home loads 15 km; the 5 / 10 / 15 km chips reload only that list. Search uses this route (with `search`, radius = Filters distance or 15) while `/api/designers` is 404; the Filters sheet offers 5 / 10 / 15 km. Cards show `distanceText` ("800 m away", "At location"), `profileBannerUrl`, `profilePhotoUrl`, `businessName`, `category`, `location`. **Backend to fix:** a store whose setup is not complete is listed (designer 19: its `/posts` answers 409 "Complete store setup first"); list live stores only. |
| "Explore by Style" (Home row, All Styles, slide `styleId`) | `styleCategories` in `GET /api/home` (**404**) | Filled from Admin → Categories → **Explore by Style** tab (`/api/super-admin/categories/styles`): `{ id, name, imageUrl, tag, designerCount }`, active only, in order. It is a different list from **Designer categories** (`GET /api/categories`, store setup), which never shows on the customer Home. A slide's `styleId` is a style `id`. Until `/api/home` sends `styleCategories` the row is hidden. |
| `DiscoveryRepository.loadFilterOptions` (Search → Filters) | `GET /api/search/filters` (**404**) | `{ categories: [{ id, label, iconKey }] }` (admin `categories/filters`). `iconKey`: bridal, saree, lehenga, blouse, gown, festive, custom, other (unknown → tag icon). Distances and price range stay in the app. 404 / empty → no categories (the Filters sheet hides Fashion Category). |
| `BannerRepository.loadBanners` (`AppBanners.refresh` at start) | `GET /api/banners` (**404**) | `ApiBannerRepository`. `{ "bookings_promo": "https://…", … }`, only replaced slots; also accepts `{ banners: {…} }`. Slots: bookings_promo, profile_header, account_created, store_live_hero, nav_reels, services_hero. Unknown or empty keys are ignored; 404 = built-in pictures. |
| `DesignerCatalogRepository.loadCategories` (sign-up, store setup, collections) | `GET /api/categories/designer` (**404**), then `GET /api/categories` (live, empty) | `{ categories: [{ id, name }] }`. The first non-empty list wins; nothing → an empty list (never a sample list). Collections use the same list. |
| Dashboard promos + tip | `GET /api/designer/dashboard` (**404**) | `promos` (`{ id, title, subtitle, buttonLabel, action, imageUrl }`, admin `designer-slides`) and `tip` (same shape or `null`, admin `designer-tip`). `action`: createPost, createReel, availability, services, tips; unknown actions are skipped. `tip: null` hides the card. Route missing or neither field sent → no promos and no tip (never sample ones). |
| Customer profile save | `PUT /api/profile` `{ fullName?, gender, location, interests }` | **Please make `interests` optional (0–6).** Setup lets customers skip interests, but the server answers 400 "Select 1–6 distinct valid fashion interests" to any save without them, so such a customer can't save gender / city. The app now shows a Fashion Interests field on Edit Profile and asks for one when the server refuses (2026-11-16). **Name (2026-11-18):** the app sends `fullName` when the customer renames themselves (email stays fixed); please accept it and return it in `GET /api/profile` / `/api/auth/me`. If the field is refused, the app saves the rest and keeps the name on the phone only. Also never store the email as `fullName`. **Validate the name on the server too (2026-11-19):** 2–50 characters, English letters (A–Z) / space / . ' - only — refuse invisible (zero-width) and right-to-left control characters, `@`, `<>`; escape names in any web/admin page. The app checks the same rule, but the server must not trust it. |
| Follow a store / the stores I follow (customer) | `PUT` / `DELETE /api/stores/{designerId}/follow` (exists) · **wanted:** `GET /api/profile/following` → `{ stores: [{ designerId, businessName, category, profilePhotoUrl, personalInfo: { displayName } }] }`, newest follow first | Follow / unfollow **connected 2026-11-15**. The list route is missing (Swagger has none): the app shows stores followed on the same phone, each checked with `GET /api/stores/{id}/social` → `followedByMe`; follows made on another phone don't show until the route exists. |
| Photo posts feed (all designers, nearest first) | `GET /api/stores/feed?latitude=&longitude=&page=&limit=` (also `/api/stores/posts`, `/api/feed`, `lat`/`lng`; optional `radiusKm`, `category`; no login needed) | **Connected 2026-11-15.** App reads `posts[]` (or `feed[]`) → `id`/`postId`, `caption`, `hashtags`, `createdAt`, `images[].url` (else `primaryImage.url`), `designer.{designerId, businessName, category, profilePhotoUrl}`, `distanceText`, `likesCount`, `likedByMe`. One page of 50 serves all Feed chips. Still wanted: save / report routes for posts. |
| Reels feed (all designers, nearest first) | `GET /api/stores/reels?latitude=&longitude=&page=&limit=` (also `/api/reels`, `lat`/`lng`; optional `radiusKm`, `category`; no login needed) | **Connected 2026-11-15.** App reads `reels[]` → `id`/`postId`, `caption`, `hashtags`, `video.url`, `designer.{designerId, businessName, displayName, profilePhotoUrl}`, `distanceText`, `likesCount`, `likedByMe`; pages while `pagination.hasMore`. |
| Public store page (full contract: [STORE_FEED_GUIDE.md](STORE_FEED_GUIDE.md)) | `GET /api/stores/{designerId}` (+ `/posts`, `/social`) | **Works since 2026-11-14, partly.** The app reads name, category, tagline, address, `profilePhotoUrl`, `profileBannerUrl`, `yearsOfExperience`, `personalInfo` (bio, About the Designer, facebook / pinterest / other / website links); reels + post count from `/posts`; followers from `/social`. **Still missing on the server (app ready):** New Arrivals + Collection. The app reads `services` / `portfolio` from this answer, else `GET /api/stores/{id}/services` and `GET /api/stores/{id}/portfolio` (same shape as `GET /api/designer/store`: `services: [{ id, title, description, price, deliveryTime, images: [{ imageId, url }] }]`, `portfolio: [{ id, category, images: [...] }]`). Picture link = `publicUrl`, else `url`, else `GET /api/stores/{id}/services/images/{imageId}` / `GET /api/stores/{id}/portfolio/images/{imageId}` (public, no login; backend "Flutter Integration Guide" 2026-11-15; `portfolioCategories` accepted too). **Live check 2026-11-15: not deployed yet** (`/api/stores/7` has no lists, `/services` and `/portfolio` 404). The designer routes (`/api/designer/store`, `/api/designer/setup/*-images`) answer 403 to customers (checked 2026-11-15), so they can't be reused. Also wanted in `GET /api/stores/{id}` and `/api/stores/nearby`: `isVerified` (Verified badge), opening hours (`opensAt` / `closesAt`), `rating` / `reviewCount`; the app hides each until it is sent, and works out the distance itself from the studio pin. |
| `resumeSession` | `POST /api/auth/refresh` + `GET /api/auth/me` / `designer/me` | Run at app start. |
| `requestPasswordReset` / `resetPassword` | `/api/auth/forgot-password/request-otp`, `/reset-password` | `verifyOtp` only checks the 6-digit format; the server checks the code at reset. |
| `UserAccountRepository.saveSetup` (Profile Setup) | `PUT /api/profile` | `gender` (`MALE` / `FEMALE` / `PREFER_NOT_TO_SAY`), `location` (the city), `interests` (`FashionInterest` codes). Fields not given are left out. |
| `StoreSetupRepository.needsSetup` | `GET /api/auth/designer/me` → `setupRequired` | After a designer logs in: `true` opens store setup (Basic Info) instead of the dashboard. |
| `StoreSetupRepository.publish` (Preview → Publish) | `POST /api/designer/setup/service-images`, `/portfolio/images?category=…`, then `/complete` | The wizard keeps every step on the phone. Publishing uploads the photos (multipart field `images`, at most 5 per request, one request at a time), then sends `basicInfo`, `collections` (price = lowest of the range, `deliveryTime` = "N days") and `portfolio` (one entry per category the designer named) with the returned `imageId`s in one `complete` call. No banner is sent: the portfolio is not the profile. The experience range is sent as whole years (its lower end). `basicInfo.phoneNumber` (`+91` + 10 digits) is the designer's private mobile number: the server saves it for the admin's store review and must never return it in a store answer (`/api/stores/…`). Server messages are shown on the Preview screen. The `validate` / `preview` endpoints are not used: `complete` checks everything. |
| `DesignerServiceRepository` (Manage Collections, Add / Edit Collection) | `GET /api/designer/store`, `POST` / `PUT` / `DELETE /api/designer/store/collections/:id`, photos to `/collection-images` | Kept photos send their id (read from their URL), new ones are uploaded first. The price sent is the lowest of the range. Delivery is sent as "N days" and read back from the number. The server has no category or status: every collection shows the store's category and is active, and hiding one shows "Hiding a collection is not available yet." |
| `DesignerPortfolioRepository` (My Portfolio) | `GET /api/designer/store`, `POST` / `PUT` / `DELETE /api/designer/store/portfolio/:id`, photos to `/portfolio/images?category=…` | `PUT` replaces the photo list, so adding or removing a photo sends the whole new list. A name the store already has → `DuplicateCategoryException` (also on 409). |
| `DesignerProfileRepository` (My Profile / Edit Profile) | `GET` / `PUT /api/designer/profile`, `PUT /photo`, `PUT /banner` (field `image`) | Facebook, Pinterest, "Other" and website map to `facebookUrl`, `pinterestUrl`, `otherUrl`, `website`. The server's `instagramUrl` has no app field and is sent back unchanged. The photo and banner are shown from `/api/designer/profile/photo` / `banner` unless the answer has a URL. Assistant number, YouTube and expertise are still mock. |
| `ContentRepository` (Create / Edit Post, Create Reel, My Reels) | `/api/designer/store/posts` (`POST /images`, `POST /videos`, `POST`, `PUT`, `DELETE`, `GET`) | The cover photo is sent first (no cover setting). A reel is a post with one video. Pinning, audience, tagged collections and reel covers are still mock. The editor's location and collection choices come from `GET /api/designer/store` (`basicInfo.studioAddress` / city, the store's collections); before 2026-11-13 they read the sample store, which is off in production, so Create Post / Create Reel could not open. A failed save shows the server's message. |
| Store Post tab + store reels (`FeedRepository.loadDesignerPosts`, `ReelRepository` for `DesignerReels` / `MyReels`) | Own store: `GET /api/designer/store/posts`; other stores: `GET /api/stores/{designerId}/posts` (needs a login token) | `ApiStorePosts` → `ApiFeedRepository` / `ApiReelRepository` (2026-11-13; before, both read the mock, so new posts never showed on the store). Picture posts go to the Post tab, video posts are reels. Reel videos play from the `/api/...` URL with the login token. Like: `PUT` / `DELETE /api/stores/{id}/posts/{postId}/like`; delete: `DELETE /api/designer/store/posts/{id}`. The store header's post count counts picture posts only. Reels have no cover picture on the server yet (the grid shows a placeholder until one is added). |
| Customer location popup (`useCurrentLocation`, `browseCity`, `setLocationEnabled`, `syncLocation`, `loadLocation`, `loadCities`) | `PUT` / `GET /api/me/location`, `GET /api/cities` (**not built yet**), plus `PUT /api/profile` `location` (live) | `ApiUserAccountRepository`. Body: `{ mode: "live", latitude, longitude, city, address }` or `{ mode: "city", city }` (§9). The city also goes to `/api/profile` so it survives a restart today. A 404 on `/api/me/location` keeps the location on the phone. `GET /api/me/location` → `{ mode, city, … }` (or inside `data`); `GET /api/cities` → `["Pune", …]`, `{ cities: […] }`, `{ data: […] }` or `[{ name }]`. **Search (2026-11-19, live):** the app sends `GET /api/cities?q=<typed text>&limit=50` as the customer types (300 ms after they stop), and `?limit=50` with no `q` for the popular list; it shows the server's matches as they come (names and aliases, e.g. "royal city" → Patiala) and reads `name` from each item. **The app has no city list of its own:** customers can only pick a city from this answer (the search box filters it), so this route must exist and list every city served. |
| Home + search distances | `GET /api/home?city=&lat=&lng=`, `GET /api/designers?q=&city=&lat=&lng=&sort=nearby\|rating&maxDistanceKm=&categories=a,b&minBudget=&maxBudget=&availableOnly=true`, `GET /api/search/suggestions?q=&city=` (**not built yet**) | `lat` / `lng` are sent only on live location; without them measure from the centre of `city`. Each designer needs `distanceKm` (and `latitude` / `longitude` for the map). `/api/designers` answers `[designer]` or `{ designers: […] }` with the same fields as Home's designers, already filtered and sorted. 404 → the app's fallback. |
| `StoreLocationRepository` (designer Store Location) | `GET` / `PUT /api/designer/store/location` (**not built yet**) | `ApiStoreLocationRepository`. Body `{ addressLine, landmark, area, city, pincode, latitude, longitude }` (pin may be `null`); answer the same, top level or in `location` / `data`, `storeName` optional. The pin is what customer distances and Get Directions use: please also return `latitude` / `longitude` (top level, `location` or `basicInfo`) and `distanceKm` / `driveMinutes` from `GET /api/stores/{id}`. While 404 the app keeps the location on the phone and starts the form from `basicInfo.studioAddress`. |
| `loadDetails` / `saveDetails` (Edit Profile) | `GET` / `PUT /api/profile` | Gender and city go to the server, and the current interests are sent back because PUT replaces the profile. The app's "Other" gender is sent as `PREFER_NOT_TO_SAY`. Name or email changes are refused with a message (no endpoint). Phone, date of birth and photo stay on the phone. `ApiUserAccountRepository` extends the mock, so every other account call is still mock. |

**Still mock, next to connect (endpoints exist):**
1. Designer store details (`PUT /api/designer/store/basic-info`), and the store page's post grid from `GET /api/stores/:id/posts`. The rest of the designer store and collections (`/api/designer/store`), portfolio, posts, and profile with photo and banner.
2. Follow / like (`/api/stores/:id/...`).
3. Availability and appointments (booking stays off at launch).

**Missing on the backend (the app keeps mock data until they exist):**
- Customer discovery: home, search, designer list, nearby designers.
- The **public store page**: details, collections, portfolio, about, hours, location.
- The feed across followed stores, reels, reviews, wishlist, the "following" list.
- Customer and designer notifications, and `GET /app/config` (booking switch).
- Coins, wallet, coupons; designer dashboard and insights.
- Help/FAQ, legal pages, banners; store location (lat/lng).
- Change password, delete or deactivate account, notification settings.
- Customer: change name or email, phone, date of birth, profile photo, location (live or chosen city), list of cities.
- Resend sign-up code, designer review status before login.
- The designer login also needs `setupRequired` used by the app to open store setup.

**Responses are partly guessed.** The README documents requests but not most answers (for example `GET /api/designer/store` and `GET /api/designer/profile`). The readers in `core/network/api_json.dart` (`ApiMap`) accept the likely key names (`id` / `serviceId`, `category` / `title`, `{ "store": {…} }` wrappers). After the first real answers, fix the key lists there.

**Pictures:** `AppImage` turns `/api/…` paths into `<API_BASE_URL>/api/…` and sends the login token and ngrok header. A token that expired while only pictures load shows the placeholder until the next API call refreshes it.

**Mock screens for a real designer:** `MockBackend.currentDesignerId` falls back to the sample store when the signed-in designer is not in the mock data, so the screens not connected yet (dashboard, bookings, insights, …) show sample data instead of failing.

**Services are called collections.** The backend is renaming "services" to "collections". The live server (its Swagger) still has `services`, `service-images` and the `services` list in `POST /api/designer/setup/complete`, so the app sends those; the new names gave "Route not found" when publishing a store. Answers are read with either name (`collections` / `services`, `collection` / `service`, `collectionId` / `serviceId`). All of them live in `core/network/api_names.dart`. **When the backend rename is deployed**, change the four constants there to `collections` / `collection-images` / `collections` / `collection`.

**Backend notes:**
- Upload field name: the README says `images` and Swagger says `image`. The app sends `images`; confirm with the backend.
- Only JPEG and PNG are accepted. iPhone photos (HEIC) are refused with the server's message.
- The setup has no "price up to" and no free-form portfolio categories; add them if the app's price range should be kept.
- Only Gmail addresses are accepted.
- Every image and video needs the Bearer token, so the image loader (`AppImage`) must send `ApiClient.authHeaders()` when stores are connected.
- Phone requests send no `Origin` header; keep that allowed in `originPolicy`.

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
| `registerUser(fullName, email, password)` | `POST /auth/register` | Starts a **pending** customer sign-up: store the bcrypt hash of the password with the pending row and email a 6-digit code. Do **not** create the account or return a token yet. Returns `{ email, fullName, expiresAt, resendsLeft }` (`SignupChallenge`). Email taken → 409 + message. |
| `verifySignupOtp(email, otp)` | `POST /auth/register/verify` | Right code → create the account and return `{ accessToken, refreshToken, user }`. Wrong → 400 `{ message, attemptsLeft }`; after 5 wrong codes, or when the pending sign-up is gone → 410 `{ message, mustRestart: true }` (map both to `OtpException`). |
| `resendSignupOtp(email)` | `POST /auth/register/resend` | New code; the old one stops working. At most 3 per sign-up and one per 30 s → 429 `{ message }`. Returns a new `SignupChallenge`. |
| `requestPasswordReset(email)` | `POST /auth/password/forgot` | Sends the OTP. |
| `verifyOtp(email, otp)` | `POST /auth/password/verify` | |
| `resetPassword(email, otp, newPassword)` | `POST /auth/password/reset` | |
| `DesignerAuthRepository.register(registration)` | `POST /designer/register` | Designer sign-up with documents. |
| `loadVerificationStatus()` | `GET /designer/verification` | Pending / approved / rejected. |

### Customer side

| Repository → method | Suggested endpoint | Notes |
|---|---|---|
| `DiscoveryRepository.loadHomeFeed(city)` | `GET /home?city=` | Hero slides, style categories, nearby + top designers, stores. `heroSlides`: `[{ id, eyebrow, title, subtitle, buttonLabel, imageUrl, styleId }]` in display order, only active ones; managed in the admin panel (Content → Home slider). `styleCategories` are also admin-managed. |
| `loadStyleCategories(city)` | `GET /styles?city=` | All "Explore by Style" categories (admin-managed): `{ id, name, imageUrl, tag, designerCount }`, where `designerCount` is designers near the customer offering that style. |
| `loadSearchSuggestions(query, city)` | `GET /search/suggestions?q=&city=` | |
| `loadFilterOptions()` | `GET /search/filters` | Distances, categories, budget range. |
| `searchDesigners(query, city, sort, filters)` | `GET /designers?q=&city=&sort=&…` | |
| `DesignerRepository.loadProfile(id)` | `GET /designers/{id}` | Whole store page: header, hours, address, owner ("About the Designer"), social links, services, portfolio covers, reels. Unknown id → 404. |
| `loadServices(designerId)` | `GET /designers/{id}/services` ✓ | Active services only. |
| `PortfolioRepository.loadCollections / loadCollection` | `GET /designers/{id}/portfolio`, `…/portfolio/{collectionId}` | |
| `AvailabilityRepository.loadSlots(designerId, date)` | `GET /designers/{id}/slots?date=` | Free time slots on that day. |
| `BookingRepository.loadBookings / loadBooking(id)` | `GET /me/bookings`, `GET /me/bookings/{id}` | Include the store's current `assistantPhone` (optional) for the Store Assistance card. |
| `FeedRepository.loadFeed(filter)` | `GET /feed?filter=` | Followed designers + posts (`FeedPage`). Not paged yet; add a cursor like `ReelPage.nextCursor` when the feed grows. |
| `loadDesignerPosts(designerId)` | `GET /designers/{id}/posts` ✓ | |
| `setLiked / setSaved / reportPost` | `PUT/DELETE /posts/{id}/like`, `…/save`, `POST /posts/{id}/report` | |
| `ReelRepository.loadReels(scope, startReelId, cursor)` | `GET /reels` ✓, `GET /designers/{id}/reels` ✓, `GET /me/reels` ✓ | Paged. |
| `setLiked / report / delete` (reels) | `PUT/DELETE /reels/{id}/like`, `POST /reels/{id}/report`, `DELETE /reels/{id}` | |
| `FollowRepository.loadFollowing / setFollowing` | `GET /me/following`, `PUT/DELETE /designers/{id}/follow` | |
| `ProfileRepository.loadProfile()` | `GET /me/profile` | Profile tab (wallet balance, wishlist count, coin balance). |
| `UserNotificationRepository.loadNotifications / markRead / markAllRead` | `GET /me/notifications`, `PUT /me/notifications/{id}/read`, `PUT /me/notifications/read-all` | Newest first: `{ id, type, title, body, createdAt, read, bookingId?, designerId?, contentId? }`. `type` is one of `appointmentReminder`, `bookingConfirmed`, `reviewRequest`, `newPost`, `newReel`, `coins`, `offer`, `system`. The unread dot on every bell comes from this list. |
| `WishlistRepository.loadSavedIds / loadWishlist / setSaved` | `GET /me/wishlist/ids`, `GET /me/wishlist` (designer cards, newest first), `PUT/DELETE /me/wishlist/{designerId}` | The hearts everywhere and the Wishlist page. Saving the same designer twice is harmless (idempotent). |
| `WalletRepository.loadWallet` | `GET /me/wallet` | `{ totalCoins, byDesigner: [{ designerId, designerName, coins, logoUrl, coverUrl, category }], activity: [{ move, designerId, designerName, title, coins, date }], activeCoupons }`. |
| `loadDesignerWallet(designerId)` | `GET /me/wallet/designers/{id}` | That designer's coins, the coupons **that designer created** which are active, not expired and not yet unlocked by this customer (cheapest first), and activity. |
| `earnForLike(designerId, contentId, isReel)` | Best done **on the server inside the like call** (`PUT /posts/{id}/like`, `PUT /reels/{id}/like`), returning `{ earned, designerCoins }` | **1 coin per post / reel per customer, ever**: store a `(userId, contentId)` row with a unique index, so unlike / like again cannot farm coins. Never award coins for liking your own content. |
| `loadCoupon(id)` / `unlockCoupon(id)` | `GET /coupons/{id}`, `POST /coupons/{id}/unlock` | Unlock in **one transaction**: check the designer's coupon is still active, check the coins with that designer ≥ cost, check it is not expired or already unlocked, deduct, then insert a **redemption row** `{ id: "FLZ-XXXX-XXXX" (7 random characters from `23456789ABCDEFGHJKMNPQRSTUVWXYZ` via a secure random generator + 1 check character, same rule as the app's `RedemptionId`; unique index, retry on clash), token (random, ≥ 20 chars, unique index), userId, offerId, designerId, code, percent, minOrder, validUntil, applicableOn (copied terms), unlockedAt, usedAt: null, billAmount: null }`. The **code is the offer's code, the same for every customer**; the redemption ID + token are per customer. Return the coupon with `code, redemptionId, qrToken`. Errors → 409 / 422 `{ message }` (→ `CouponException`). |
| `loadMyCoupons()` | `GET /me/coupons` | Active, used (with `usedAt`) and expired, each with `code, redemptionId, qrToken`. The app draws the QR as `flaunze://redeem/<token>`. A coupon becomes used only through the designer's redeem call below. |
| `UserAccountRepository` (details, cities, location, notifications, help, feedback, password, sessions, privacy, data export, delete account) | `GET/PUT /me`, `GET /cities`, `GET/PUT /me/location`, `/me/notification-settings`, `GET /help`, `POST /feedback`, `PUT /me/password`, `GET/DELETE /me/sessions…`, `GET/PUT /me/privacy`, `POST /me/export`, `DELETE /me` | See [lib/features/user/account/domain/user_account.dart](lib/features/user/account/domain/user_account.dart) for every field. Errors → `AccountException('message')`. |

### Designer side

| Repository → method | Suggested endpoint | Notes |
|---|---|---|
| `DesignerAccountRepository.loadAccount()` | `GET /designer/me` | Gives the store id the designer pages use. |
| `DesignerDashboardRepository.loadDashboard()` | `GET /designer/dashboard` | Owner first name + store verified status, stats, upcoming bookings, promo slides and the growth tip (admin content), and the booking trend (this month, last month, recent months). |
| `DesignerProfileRepository.loadProfile / saveProfile` | `GET/PUT /designer/profile` | Name, contact, optional **`assistantPhone`** (10–13 digits, not the designer's own number; empty = none; public on the store page `GET /designers/{id}` and on customers' bookings), bio, **website + social links (YouTube, Facebook, Pinterest, Other)**, avatar and banner photos. The customer store page shows exactly these links. Errors → `ProfileException`. |
| `loadExpertise / saveExpertise / loadSkillOptions` | `GET/PUT /designer/expertise`, `GET /catalog/skills` | About me, experience, languages, skills: shown under "About the Designer". |
| `DesignerServiceRepository` (list, get, create, update, activate, delete, categories) | `/designer/services…` | Missing id → `ServiceNotFoundException`. **Limit: at most 10 New Arrivals per store** (`maxStoreServices`), counting drafts and switched-off ones: refuse the 11th create with 422 `{ message: "You can add up to 10 new arrivals. Delete one to add another." }`. Per item: title ≤ 100, description ≤ 500, price ≥ ₹2,000, top price ≥ price, delivery 1–365 days, ≤ 5 photos. |
| `DesignerPortfolioRepository` (categories, images) | `/designer/portfolio…` | Duplicate name → `DuplicateCategoryException`; missing → `PortfolioCategoryNotFoundException`. |
| `ContentRepository` (posts + reels: list, get, create, update, delete, pin, editor options) | `/designer/posts…`, `/designer/reels…` | Missing → `ContentNotFoundException`. |
| `DesignerBookingRepository` (list, stats, one, notes, client) | `/designer/bookings…`, `/designer/clients/{name}` | |
| `DesignerAvailabilityRepository` (weekly hours, blocked dates) | `GET/PUT /designer/availability`, `/designer/availability/blocks…` | Feeds the customer's time slots. |
| `StoreLocationRepository.load / save / detect` | `GET/PUT /designer/store/location` ✓ | Errors → `StoreLocationException`. |
| `StoreSetupRepository.publish(draft)` | `POST /designer/store` | First-time store setup. |
| `DesignerNotificationRepository` (list, mark read, mark all) | `GET /designer/notifications`, `PUT …/{id}/read`, `PUT …/read-all` | |
| `DesignerInsightsRepository` | `GET /designer/analytics` ✓, `GET /designer/content/{id}/insights` ✓ | |
| `DesignerReviewsRepository.loadReviews()` | `GET /designer/reviews` ✓ | |
| `DesignerCouponRepository.loadCoupons / loadCoupon` | `GET /designer/coupons`, `GET /designer/coupons/{id}` | `{ id, code, discountPercent, minOrder, costCoins, validUntil, status: active\|paused\|expired, applicableOn, unlockedCount, redeemedCount }`. Only the signed-in designer's own coupons (404 otherwise → `CouponNotFoundException`). |
| `createCoupon / updateCoupon(CouponDraft)` | `POST /designer/coupons`, `PUT /designer/coupons/{id}` | Body `{ discountPercent, minOrder, costCoins, validUntil, applicableOn, active }`. **Validate on the server**: percent 1–90, minOrder 0–10,00,000, costCoins 1–10,000, validUntil after today and at most 1 year ahead, applicableOn ≤ 80 chars. The server makes the code unique. Edits only change **new** unlocks: copy the terms into the customer's coupon row at unlock time. |
| `findRedemption(tokenOrId)` | `GET /designer/redemptions/lookup?q=` | `q` is the scanned token or a typed `FLZ-…` ID (the app has already checked the check character; validate it again on the server). Only redemptions of **this designer's** offers (another store's → 403 "This coupon is for another store…", unknown → 404). Returns `{ id, customerName, code, discountPercent, minOrder, validUntil, applicableOn, unlockedAt, status: ready\|used\|expired, usedAt?, billAmount? }` (→ `CouponRedemption`; errors `{ message }` → `RedemptionException`). Rate-limit lookups so tokens / IDs cannot be guessed. |
| `redeem(id, billAmount)` | `POST /designer/redemptions/{id}/redeem` `{ billAmount }` | **One transaction with a row lock**: still unused, not expired, `billAmount ≥ minOrder` (and ≤ 1,00,00,000); set `usedAt`, `billAmount`, `redeemedBy`, bump the offer's `redeemedCount`. A second call → 409 "This coupon was already redeemed." Optionally notify the customer. Discount = round(bill × percent / 100). |
| `loadRedemptions()` | `GET /designer/redemptions?status=used` | This store's redeemed coupons, latest first (Recently Redeemed list). |
| `setActive(id, active)` / `deleteCoupon(id)` | `PATCH /designer/coupons/{id}` `{ active }`, `DELETE /designer/coupons/{id}` | Paused or deleted coupons disappear from customers' wallets and cannot be unlocked; coupons already unlocked stay usable until they expire (soft delete). |
| `AccountSettingsRepository` (notification settings, password, deactivate, delete, data export) | `/designer/settings…` | Errors → `AccountException`. |
| `SupportRepository` (topics, articles, feedback) | `GET /support`, `GET /support/articles…`, `POST …/feedback` | |
| `DesignerCatalogRepository` (categories, experience ranges, delivery times, professions) | `GET /catalog/…` | Admin-managed pick lists. |

### Shared / admin content

| Repository → method | Suggested endpoint | Notes |
|---|---|---|
| `LegalRepository.load(doc)` | `GET /legal/{slug}` ✓ | Slugs `terms`, `privacy` (customers), `designer-terms`, `designer-privacy` (designers). The app ships the approved text (`legal_texts.dart`); the server only needs to serve these slugs if the text should change without an app update. |
| `BannerRepository.loadBanners()` | `GET /banners` | Map of banner slot → image URL, so marketing can swap banners without an app update. |
| `AppConfigRepository.loadFeatures()` | `GET /app/config` (public, no login needed, cache it a few minutes) | `{ "features": { "booking": false } }` → `FeatureFlags`. **Turns booking on without an app update**: set `booking` to `true` in your database / admin and every app shows booking the next time it starts or comes back to the foreground. Missing or non-`true` values mean off. While booking is off the server should also **refuse booking calls** (`POST /bookings`, availability, slots → 403 `{ message }`) and **not send booking notifications**, because an old or modified app could still call them. |

#### Feature switch example (Node.js / Express)

```js
// Stored in your database (or an env var) so you can flip it any time.
app.get('/app/config', async (req, res) => {
  const booking = await settings.get('feature.booking'); // true / false
  res.set('Cache-Control', 'public, max-age=300');
  res.json({ features: { booking: booking === true } });
});

// Guard every booking endpoint the same way.
const requireBooking = async (req, res, next) =>
  (await settings.get('feature.booking')) === true
    ? next()
    : res.status(403).json({ message: 'Booking is not available yet.' });
app.use(['/bookings', '/me/bookings', '/designer/bookings',
         '/designer/availability', '/designers/:id/slots'], requireBooking);
```

---

## 5. Things the backend work must add (not in the interfaces yet)

These are marked `TODO` in the code. Each needs a new repository method, and an endpoint, before it is real:

| Feature | Today | Needs |
|---|---|---|
| **Create a booking** | Book Appointment goes straight to "Appointment Confirmed"; nothing is saved (`book_appointment_screen.dart`). | `BookingRepository.createBooking(request)` → `POST /bookings`, called before showing the confirmation. |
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

## 9. Example: the store page response

`GET /designers/{id}` is the largest contract, so here is a sample of what the app needs. Field names are a suggestion; whatever the server sends, the `fromJson` mapper turns it into [`DesignerProfile`](lib/features/user/designer_profile/domain/designer_profile.dart).

```json
{
  "id": "aarna-couture",
  "name": "Aarna Couture",
  "handle": "aarna.couture",
  "isVerified": true,
  "tagline": "Premium Bridal & Festive Wear",
  "bio": "Bridal, festive and contemporary wear designed for your special moments.",
  "rating": 4.8,
  "reviewCount": 120,
  "postCount": 9,
  "followerCount": 12500,
  "logoUrl": "https://cdn.designhub.app/stores/aarna/logo.jpg",
  "bannerUrl": "https://cdn.designhub.app/stores/aarna/banner.jpg",
  "categories": ["Bridal Wear", "Custom Design"],
  "area": "Indiranagar, Bangalore",
  "address": "12th Main Road, Indiranagar, Bangalore - 560038",
  "latitude": 12.9784,
  "longitude": 77.6408,
  "distanceKm": 1.2,
  "driveMinutes": 5,
  "opensAt": "2026-10-19T10:00:00+05:30",
  "closesAt": "2026-10-19T20:00:00+05:30",
  "owner": {
    "name": "Aarna Singh",
    "role": "Founder & Designer",
    "photoUrl": "https://cdn.designhub.app/stores/aarna/owner.jpg",
    "about": "Aarna Couture is led by Aarna, a passionate fashion designer…",
    "experienceYears": 8,
    "languages": ["English", "Hindi", "Kannada"],
    "skills": ["Zardozi", "Hand embroidery"],
    "specializations": ["Bridal Wear", "Custom Design"]
  },
  "socialLinks": [
    { "network": "youtube", "url": "https://youtube.com/@aarnacouture" },
    { "network": "pinterest", "url": "https://pinterest.com/aarnacouture" }
  ],
  "services": [
    { "id": "aarna-s1", "title": "Bridal Lehenga", "price": 15000, "priceMax": 25000, "turnaroundDays": 7, "imageUrl": "https://…" }
  ],
  "portfolio": [
    { "id": "p1", "title": "Bridal", "imageUrl": "https://…", "collectionId": "bridal" }
  ],
  "reels": [
    { "id": "r1", "title": "Timeless bridal elegance", "tag": "Bridal", "views": 2400, "thumbnailUrl": "https://…", "posterUrl": "https://…", "durationSeconds": 18, "postedAt": "2026-10-12T09:30:00Z", "isPinned": false }
  ]
}
```

Things to know:

- **Distance and drive time depend on the customer.** The server works them out from the signed-in customer's saved location (`/me/location`), so they differ per customer.
- **Where the customer browses (`/me/location`)** is one of two modes, set from the app's location popup:
  - live: `{ "mode": "live", "latitude", "longitude", "city", "address" }`, from GPS;
  - city: `{ "mode": "city", "city": "Pune" }`, for a city the customer picks from `GET /api/cities`, with no coordinates.
  In city mode, measure distances from the city centre (geocode the name on the server). An unknown city returns an empty list, not an error. This is **not a delivery address**: the app never asks for one. Keep the values for records and analysis (which cities people browse), never for showing designers. The app has no saved addresses (no `/me/addresses`). `GET /cities` returns the popular cities shown as chips.
- **Hours are for today.** Leave out `opensAt` and `closesAt` (or send `null`) when the store is closed today; the page then shows "Closed Today".
- **Social links are exactly what the designer saved** on Edit Profile (`youtube`, `facebook`, `pinterest`, `other`, `website`). Leave out empty ones. An unknown network name is shown as "Other".
- **Services have a price range:** `price` is the lowest and `priceMax` the highest, in whole rupees. Send `priceMax` equal to `price` (or omit it) for a fixed price. The designer's create / update service calls send both and the server must check `priceMax >= price`. The budget search should match services whose range overlaps the budget.
- **Customers see only active services.** Drafts and inactive services stay out of this response.
- **`owner` is optional.** Without it the "About the Designer" section is hidden.

---

## 10. Phone features that need no backend

These open other apps on the phone and work the same with mock or real data. They sit behind small interfaces only so tests can replace them. Do not move them to the server.

| Feature | Interface (in `lib/core/`) | What it does |
|---|---|---|
| Get Directions | `MapsLauncher` (`utils/maps_launcher.dart`) | Opens Google Maps with the store's pin or address. |
| Share store | `ShareLauncher` (`utils/share_launcher.dart`) | Phone share sheet. Only the link domain needs the backend (§5). |
| Connect with Designer buttons | `LinkLauncher` (`utils/link_launcher.dart`) | Opens YouTube, Facebook, Pinterest or a website. |
| Add to Calendar | `CalendarLauncher` (`utils/calendar_launcher.dart`) | Adds the appointment to the phone's calendar. |
| Phone / email links | `ContactLauncher` (`utils/contact_launcher.dart`) | Opens the dialer or mail app. |
| Current location | `DeviceLocation` (`location/device_location.dart`) | GPS. Only the chosen location is saved to the server, via `/me/location` or the store location. |

---

## 11. Connecting a Node.js (Express) backend

The app does not care what the server is written in; it only sends HTTP requests and reads JSON. This section covers what a Node.js API has to agree on with the app, and how to reach it during development.

### 11.1 What the Node API must agree on

| Topic | The app expects | In Express |
|---|---|---|
| Base path | Every route under one prefix, e.g. `/v1`. The app's `API_BASE_URL` ends with it. | `app.use('/v1', router)` |
| JSON | `Content-Type: application/json`, camelCase keys (`reviewCount`, not `review_count`). | `app.use(express.json({ limit: '1mb' }))` |
| Dates | ISO 8601 strings with a time zone (`2026-10-19T10:00:00+05:30`). | `date.toISOString()` |
| Money | Whole rupees as numbers (`15000`), not formatted strings. The app formats them. | |
| Login | `POST /v1/auth/login` → `{ accessToken, refreshToken, user }`. | See §12.2 |
| Auth header | `Authorization: Bearer <accessToken>` on every call after login. | Auth middleware |
| Errors | Non-2xx status + `{ "message": "Text the user can read" }`. 401 = token missing or expired, 403 = not allowed, 404 = not found, 422 = invalid input. | One error handler, below |
| Lists that grow | `{ items: [...], nextCursor: "…" or null }` | Feed, reels, bookings |
| Uploads | `multipart/form-data`, field name agreed per route; response = the saved object with its new image URL. | `multer` |

A single error handler keeps every response in that shape. It never sends stack traces:

```js
// Last middleware in app.js
app.use((err, req, res, next) => {
  const status = err.status || 500;
  if (status >= 500) console.error(err); // server log only
  res.status(status).json({
    message: status >= 500 ? 'Something went wrong. Please try again.' : err.message,
  });
});
```

The app's `ApiClient` (§3, Step 2) reads `message` and turns it into the exceptions the screens already show (§7).

### 11.2 Mapping routes to the app

Use the tables in §4: each repository method needs one route. If your Node routes already exist with different paths, keep them. Write each `Api…Repository` against your real paths; no screen changes. For each route, check:

1. **The response has every field the domain model needs.** Compare with the model file linked in §4, and with the store page example in §9.
2. **The `fromJson` mapper sits in the app's `data/` folder** (`lib/features/<side>/<feature>/data/`), next to the mock.

### 11.3 Reaching your Node server while developing

Your phone or emulator cannot open `localhost` on your PC:

| Device | `API_BASE_URL` |
|---|---|
| Android emulator | `http://10.0.2.2:3000/v1` |
| iOS simulator | `http://localhost:3000/v1` |
| Real phone on the same Wi-Fi | `http://<your PC's LAN IP>:3000/v1` (start Node with `app.listen(3000, '0.0.0.0')`) |
| Staging / production | `https://api.your-domain/v1` (always HTTPS) |

```bash
flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://10.0.2.2:3000/v1
```

Android blocks plain `http://` by default, and that is how it should stay in release builds. Allow it **only in debug** with a debug-only network config:

1. Create `android/app/src/debug/res/xml/network_security_config.xml`:

   ```xml
   <network-security-config>
     <domain-config cleartextTrafficPermitted="true">
       <domain includeSubdomains="false">10.0.2.2</domain>
       <domain includeSubdomains="false">localhost</domain>
       <!-- add your PC's LAN IP here for a real phone -->
     </domain-config>
   </network-security-config>
   ```

2. Create `android/app/src/debug/AndroidManifest.xml`. Release builds never use this file:

   ```xml
   <manifest xmlns:android="http://schemas.android.com/apk/res/android"
       xmlns:tools="http://schemas.android.com/tools">
     <application android:networkSecurityConfig="@xml/network_security_config"
         tools:ignore="UnusedAttribute" />
   </manifest>
   ```

On iOS, the simulator reaches `localhost` without changes. For a real iPhone over plain `http`, add an `NSAppTransportSecurity` exception only in a debug configuration. Never ship `NSAllowsArbitraryLoads`.

---

## 12. Security: keeping data from leaking

Rule zero: **the phone is not trusted.** Anything inside the app (code, strings, `--dart-define` values) can be read by someone who downloads the APK. Anything the app sends can be changed by the sender. So the server decides who may see and change what, and the app only keeps what it must.

### 12.1 Never put secrets in the app

- **`--dart-define` values end up in the app file.** `API_BASE_URL` and `MEDIA_BASE_URL` are fine there because they are public. Never put database URLs, JWT secrets, admin keys, payment keys, email/SMS provider keys or cloud storage keys there, nor anywhere else in the Flutter code.
- **Those secrets live only on the server**, in environment variables (`process.env.JWT_SECRET`). Keep `.env` out of git.
- **If the app needs a third-party service that uses a secret** (for example image uploads to S3 or Cloudinary), the Node server signs a short-lived upload URL and the app uses only that URL.

### 12.2 Login tokens

**Server (Node):**

- Hash passwords with `bcrypt` (cost 12) or `argon2`. Never store them in plain text, and never send a hash back.
- Issue a **short-lived access token** (JWT, about 15 minutes) and a **refresh token** (random, about 30 days). Store only a hash of the refresh token in the database, so it can be revoked. Give each refresh token one use: every refresh returns a new pair and invalidates the old one.
- `POST /v1/auth/refresh` swaps a refresh token for a new pair. `POST /v1/auth/logout` deletes the refresh token. Changing the password or deleting the account revokes all of that user's refresh tokens (the app's "Log out of all devices" and session list use this).
- Put only the user id and role in the JWT. It is readable by anyone who has it; it is only signed, not encrypted.

**App: already built (stays signed in until logout):**

| Where | What it does |
|---|---|
| [lib/core/session/session_store.dart](lib/core/session/session_store.dart) | `SecureSessionStore` keeps the profile and the two tokens in `flutter_secure_storage`: Android Keystore-backed AES-GCM, and the iOS Keychain with `first_unlock_this_device` (never synced to iCloud or restored to another phone). The phone's position and any password are never written. After a reinstall, any login left in the iOS Keychain is wiped. Tests use `MemorySessionStore`. |
| [lib/core/session/session.dart](lib/core/session/session.dart) | `Session.signIn(user, tokens: …)` saves the login; `Session.update` saves profile changes. `Session.signOut()` wipes memory and storage and runs `signOutHooks`. `Session.accessToken` / `refreshToken` are for the API client only; `Session.updateTokens` stores refreshed ones. |
| [lib/main.dart](lib/main.dart) | Before the first screen: `Session.restore()`, so a saved login opens on Home (Welcome is skipped by `authRedirect`). After the first frame, `AuthRepository.resumeSession(saved)` checks it with the server: `null` → sign out and go to Welcome; no network → keep the saved login. The sign-out hooks clear the image caches and replace `Services.instance`, so no data from the previous account stays in memory. |
| Android | `allowBackup="false"`, `fullBackupContent="false"` and `res/xml/data_extraction_rules.xml`, so the saved login is never backed up or moved to a new phone. `minSdk` 24. |

**App: still to do when the Node API arrives:**

| File | Change |
|---|---|
| `ApiAuthRepository.login` / `verifySignupOtp` | The server returns `{ accessToken, refreshToken, user }`. Call `Session.signIn(user, tokens: AuthTokens(...))` from the screen, or have the repository return the tokens with the user. |
| `ApiAuthRepository.resumeSession(saved)` | `POST /v1/auth/refresh` with `Session.refreshToken` → `Session.updateTokens(new pair)`, then `GET /v1/me` → return the user. Return `null` on 401 (revoked or expired), and throw on network errors. |
| `lib/core/network/api_client.dart` (new, §3) | Send `Authorization: Bearer ${Session.accessToken}`. On a 401, refresh once and retry; if that fails, `Session.signOut()` and go to Welcome. Set a timeout on every request (e.g. 20 s). Never log the tokens. |
| `profile_screen.dart`, `my_profile_screen.dart` (Logout) | Call `POST /v1/auth/logout` (revokes the refresh token on the server) before `Session.signOut()`. The `TODO(backend)` lines mark the spot. |

### 12.3 The server checks every request: the most important part

Most data leaks come from the server trusting ids sent by the app. In Node:

- **Auth middleware on every route** except login, register, password reset, the public store / home routes and legal pages.
- **Take the user from the token, never from the request body.** `GET /v1/me/bookings` uses `req.user.id`. Never accept a URL like `/bookings?userId=…` for "my" data.
- **Ownership checks on every write and on private reads.** A designer may edit only their own services, posts, reels, portfolio, availability and store location (`WHERE store_id = req.user.storeId`). A customer may see only their own bookings. Return 404, not 403, for other people's items, so ids cannot be guessed.
- **Role checks:** customer routes and `/designer/...` routes check `req.user.role`. The app's routing guard is only for convenience; it is not security.
- **Validate every input** with `zod` or `joi`: types, lengths (bio ≤ 500, caption ≤ 2200, as the app's forms already limit), allowed values, and URL formats for social links (`https://` only). The app's checks help users, but the server must repeat them.
- **Use parameterized queries or an ORM** (Prisma, Sequelize, Mongoose). Never build SQL from strings.
- **Rate-limit** login, register, OTP and password reset (`express-rate-limit`), and lock out repeated wrong OTPs.
- **One-time codes:** generate them with `crypto.randomInt(0, 1_000_000)` (never `Math.random`). Store only a hash (e.g. SHA-256 with a server secret), not the code. Expire them after 10 minutes, allow 5 wrong tries, then delete the pending sign-up. Compare with `crypto.timingSafeEqual`. Never return the code in a response or log it. The limits match `lib/core/config/auth_config.dart`.
- **Uploads:** check file type by content (not by name), size (5 MB per photo, as the app says), and how many; strip location data (EXIF) from photos; store them under random names.

### 12.4 Send only what each screen needs

- **Shape every response** with a function such as `toPublicDesigner(row)`. Never `res.json(dbRow)`, which leaks password hashes, internal flags, emails and phone numbers as soon as a column is added.
- **Public store data** (`GET /designers/{id}`) is public: name, photos, services, hours, address, social links. Never include the owner's email, phone, account id or verification documents.
- **Client details** (name, phone, email) go only to the designer of that booking, and only in their booking routes.
- **Designer verification documents** (ID, GST, uploaded at sign-up) are never returned to any app screen. Only admins see them.
- **Lists:** cap page size on the server (e.g. `limit ≤ 50`) so no one can download every user in one call.

### 12.5 Transport

- **HTTPS everywhere outside your PC**: TLS 1.2+, HTTP redirected to HTTPS, `helmet()` for headers. Media URLs must also be `https://`.
- **CORS** does not protect a mobile app. Configure it only if you also have a web front end, and then with an explicit allow-list (never `*` with credentials).
- **Optional, later:** certificate pinning in `ApiClient`, for extra protection on hostile Wi-Fi. Plan certificate rotation before turning it on.

### 12.6 The app itself

| Where | Change | Why |
|---|---|---|
| `android/app/src/main/AndroidManifest.xml` `<application>` | Add `android:allowBackup="false"` (it is missing, so Android backs up app data by default). | Cached data and session files do not end up in cloud or USB backups. |
| `android/app/build.gradle(.kts)` `release` block | Use your own release signing key (it signs with the **debug** key today), and turn on `isMinifyEnabled = true`. | A debug-signed app can be replaced by anyone; minifying shrinks and hides the Android code. |
| Release build command | `flutter build apk --release --obfuscate --split-debug-info=build/symbols` (same for `appbundle` / `ipa`). Keep `build/symbols` private; it is needed to read crash reports. | Makes the Dart code much harder to read. |
| Logging | Never log tokens, passwords, OTPs or full API responses. `debugPrint` is fine for development, but wrap anything sensitive in `if (kDebugMode)`. The only log today is the mock warning in `services.dart`. | Device logs can be read by other tools. |
| Mock data | `lib/core/mock/mock_accounts.dart` holds the test passwords (`User@1234`, `Designer@1234`). Once `Services.api()` uses real repositories, check that a release build no longer contains them: `strings build/app/outputs/flutter-apk/app-release.apk \| grep Designer@1234` should print nothing. | Test logins must not ship in the store app. |
| Error messages | Show the server's `message` (written for users); never show raw exceptions or stack traces. The screens already do this (§7). | Internal details help attackers. |
| Optional | Hide sensitive screens (bookings with client phone numbers) from the app switcher or screenshots with a screen-security plugin. | Shoulder-surfing and screenshots. |

### 12.7 Security checklist before going live

1. No secrets in the Flutter code or `--dart-define`; server secrets only in environment variables.
2. Passwords hashed; access tokens 15 min; refresh tokens rotating, hashed and revocable.
3. Tokens only in `flutter_secure_storage`; cleared on logout, with the image cache cleared too.
4. Every route behind auth middleware, except the public ones listed in §12.3.
5. User and store ids taken from the token; ownership checked on every private read and write.
6. Inputs validated on the server; queries parameterized; uploads checked.
7. Responses shaped per screen: no hashes, documents or other people's contact details.
8. Rate limits on login, OTP and password reset.
9. HTTPS only in staging and production; cleartext allowed only by the debug-only Android config.
10. `allowBackup="false"`, a real release key, an obfuscated build, and no test passwords in the release file.

---

## 13. Checklist

1. Add `http` (or `dio`) and `flutter_secure_storage` to `pubspec.yaml`.
2. Create `lib/core/network/api_client.dart` (base URL, token, refresh on 401, timeouts, JSON, `ApiException`).
3. Add the tokens to `Session` and secure storage; revoke them on logout (§12.2).
4. For each feature: write `Api…Repository` + its JSON mapper, throwing the exceptions in §7. A sensible order, so the app is usable at each step:
   1. Sign-in (`AuthRepository`).
   2. Home and search (`DiscoveryRepository`).
   3. The store page (`DesignerRepository`, §9).
   4. Booking: slots, create booking (§5) and the bookings list.
   5. Feed and reels.
   6. The designer side.
5. Register each in `Services.api()`; leave unfinished ones on mock.
6. Add the missing pieces in §5 (create booking first).
7. Build with `--dart-define=USE_MOCK=false --dart-define=API_BASE_URL=… --dart-define=MEDIA_BASE_URL=…`.
8. Keep `flutter test` on the mocks.
9. For local development against Node, add the debug-only Android network config (§11.3).
10. Before release, go through the security checklist (§12.7).

**Photo uploads (2026-11-17):** the app scales every picked photo to max 1920 px (longest side) and JPEG quality 80 before upload (posts, New Arrivals, Collection, profile / banner). The server still converts to WebP and keeps its 5 MB limit.

**Guest browsing (2026-11-18):** the app lets customers browse without logging in, calling only the public routes with no token: `/api/stores/nearby`, `/api/stores/{id}` (+ `/posts`, `/social`, `/photo`, `/banner`, `/services`, `/portfolio`), `/api/stores/feed`, `/api/stores/reels`, `/api/home-slides`, `/api/cities`. Please keep these readable without a login. `/api/home` may require one (the app then builds Home from the public routes).
