# AGENT_CONTEXT.md — working memory for AI agents

**Read this first in every session. Update it at the end of every task** (add to the Work log, fix "Current state" and "Open items").
Keep it short: the details live in the guides below; this file says *where we are* and *what was done*.

---

## 1. Project in one paragraph

**Flaunze** (`design_hub`): a Flutter app to discover and book fashion designers. One app, two sides: **user** (customer) and **designer** (store owner). Feature-first architecture: `features/<side>/<feature>/{domain,data,presentation}`. Screens never touch data directly: Screen → repository interface → `Mock…Repository` (default) or `Api…Repository` (backend). Mock vs API is chosen in one place: [lib/app/di/services.dart](lib/app/di/services.dart) (`Services.mock()` / `Services.api()`).

## 2. Doc map (where to look)

| File | What it holds |
|---|---|
| [CODE_GUIDE.md](CODE_GUIDE.md) | Every screen, widget, rule and decision. **Update it with every screen built.** |
| [BACKEND_GUIDE.md](BACKEND_GUIDE.md) | API wiring, endpoints, what is connected / missing (§2.1), security (§12) |
| [STORE_FEED_GUIDE.md](STORE_FEED_GUIDE.md) | Store page / posts / reels / portfolio API shapes |
| [PRD (1).md](PRD%20(1).md) | Product requirements |
| [UI_AUDIT.md](UI_AUDIT.md), [COLOR_AUDIT.md](COLOR_AUDIT.md), [docs/](docs/) | UI and colour audits |

## 3. Hard rules (do not break)

- **Fonts:** Playfair Display (logo/headings, `AppText.heading`) + Montserrat (buttons/nav/body, `AppText.body`) only.
- **Icons:** Iconscout Unicons (line) via `AppIcon` / `AppIcons`. No AI-made or Figma-exported icons.
- **No hard-coded backend data:** each screen gets a repository interface + Mock repo; images via `AppImage`, numbers/dates via `Formatters`.
- **User vs designer:** user-only code in `features/user/`, designer-only in `features/designer/`. A page both sides see = **one screen with a role switch**, not two copies.
- **One mock designer everywhere:** `aarna-couture` (`MockBackend.signedInDesignerId`).
- **Light theme only** (no dark mode).
- **Names on screen ≠ code names:** services show as "New Arrivals"/"Collections", portfolio as "Collection". Code, routes and API fields keep `services` / `portfolio`.
- Booking is behind the `AppFeatures` booking flag (off for first launch); wrap booking UI in `BookingFeature`.
- Commit only when asked. Work branch: `Rohan`; main branch: `main`.

## 4. Commands

```bash
flutter pub get
flutter run                                   # mock data (default)
flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=<server>   # real API
flutter run --dart-define=MOCK_SCENARIO=empty # slow | empty | error states
flutter run --dart-define=FEATURE_BOOKING=true
flutter analyze
flutter test                                  # tests in test/ (fake server for Api… repos)
flutter build apk --release                   # always check login persistence on release
./tool/build_apk.ps1 real [-Release] [-Install]   # APK on the real server (default ngrok URL; -Server to change)
./tool/build_apk.ps1 mock [-Release] [-Install]   # APK on mock data
```

Test logins (mock): `user@designhub.test` / `User@1234`, `designer@designhub.test` / `Designer@1234`, `pending@designhub.test` / `Designer@1234`.

## 5. Current state (keep this up to date)

- Mock mode: all screens on both sides work on mock data.
- API mode: auth, session, profile, store setup, designer store/collections/portfolio/posts/reels, home feed, home slider are connected. Full list of connected vs missing endpoints: BACKEND_GUIDE §2.1.
- Booking: built but hidden (feature flag off).
- Guest mode: "Skip" lets customers browse without an account (likes, follows, saves, coins and account pages ask them to log in).

## 6. Open items / next steps

- Backend must refuse an 11th New Arrival per store (422 with the limit message).
- Store page redesign (Nov 14 screenshots): data + UI changes in progress, not finished/verified yet.
- Backend must serve `GET /api/cities` (the city picker has no built-in list in the API build).
- Backend: `GET /api/stores/{id}` must add `services` (New Arrivals) and `portfolio` (Collection) with public image URLs; customers see both empty until then.
- Search: `/api/designers` and `/api/search/suggestions` still 404; designer search uses `/api/stores/nearby` meanwhile.
- Backend: `/api/stores/nearby` must list live stores only (setup complete).
- Backend: `GET /api/profile/following` (the stores a customer follows) — app falls back to follows made on the same phone until it exists.
- Backend: `PUT /api/profile` should accept 0 interests (setup lets customers skip them); today it needs 1–6 on every save.
- Backend: `PUT /api/profile` should accept `fullName` (customer name change) and never store the email as `fullName` at sign-up.
- Backend: store answers have no `isVerified`, opening hours, rating or drive time yet; the app hides those until sent.
- Old TODOs: CODE_GUIDE §5 (Decisions & TODOs).

## 7. Work log (newest first)

Format: `YYYY-MM-DD — what changed — main files — tests`.

- **2026-11-18** — Guest mode ("Skip" on Welcome + customer Login): `Session.startGuest()` = customer session id `guest`, no tokens, never saved. Guests browse Home, search, stores, Feed, Reels; like / save / follow / wishlist call `requireAccount()` → "Log in to continue" sheet (Log in / Create account end the guest visit first). Router: account pages (`/profile/*`, notifications, following, bookings) → Profile, which shows the guest panel. ApiClient never refreshes / signs out a guest on 401; Home falls back to public slider + nearby when `/api/home` refuses a guest. — `session.dart`, `api_client.dart`, `auth_guard.dart`, `require_account.dart`, `welcome_screen.dart`, `login_screen.dart`, `profile_screen.dart`, reels / feed / store / wishlist handlers, `api_follow_repository.dart`, `api_discovery_repository.dart` — `test/guest_mode_test.dart`.
- **2026-11-18** — Customer name editable, email fixed: Edit Profile's email is read-only (lock + "can't be changed"), the name saves via `PUT /api/profile` `fullName` (if the server refuses that field, the rest saves and the name stays on the phone); `realName()` (`core/utils/names.dart`) treats a name that is the email (sign-up details skipped) as no name → Profile shows "Add your name". — `api_user_account_repository.dart`, `api_auth_repository.dart`, `user_edit_profile_screen.dart`, `profile_screen.dart`, `names.dart` — `test/api_profile_test.dart`, `test/user_account_test.dart`.
- **2026-11-18** — Reels like animation: the like that shows the "+1 Coin Earned!" popup (first coin of the app run) shows only the coin; every other like (button or double tap) plays the Instagram-style big heart; double tap on a liked reel still pops the heart. `LikeRewards.onLiked` now returns `true` when it showed the popup; `ReelView.heartTrigger` lets the screen play the heart. Feed posts unchanged (heart on double tap). — `like_rewards.dart`, `reels_screen.dart`, `reel_view.dart` — `test/reel_double_tap_test.dart`.
- **2026-11-18** — Reels: double-tap heart not showing on the phone → the reel player's GestureDetector is now `HitTestBehavior.opaque` (the whole reel takes taps, also over the playing video texture); sound button moved under the like button. Not yet confirmed on the device (phone not connected). — `reel_video.dart`, `reel_view.dart` — `test/reel_double_tap_test.dart`.
- **2026-11-18** — Reels: double-tap shows the big heart (every time, like the Feed) and likes once (never unlikes), with a light haptic; the side heart pops when it turns liked. The Feed's heart animation moved to a shared `LikeBurst` (`core/widgets/like_burst.dart`, `size` param). Own reels (no likes) ignore the double tap. — `reel_view.dart`, `like_burst.dart`, `feed_post_card.dart` — `test/reel_double_tap_test.dart`.
- **2026-11-17** — Photos shrunk on the phone before upload (backend request): `GalleryMediaPicker.pickImages` asks image_picker for max 1920 px longest side, JPEG quality 80 (~20 MB of camera photos → under 1.5 MB; also keeps photos under the 5 MB limit). No new package (flutter_image_compress not needed). Videos unchanged. — `lib/core/media/media_picker.dart`.
- **2026-11-16** — One-command mock / real builds: `tool/build_apk.ps1 mock|real [-Release] [-Install] [-Server url]` and VS Code Run configs "Flaunze (real data)" / "(mock data)" (`.vscode/launch.json`); the switch stays `ApiConfig.useMockData` (`--dart-define=USE_MOCK`), default mock so `flutter test` is unchanged; the app logs `Flaunze: MOCK data` / `REAL data (url)` at start. — `tool/build_apk.ps1`, `.vscode/launch.json`, `api_config.dart`, `main.dart`.
- **2026-11-16** — New opening animation: `SplashGate` now animates the crisp wordmark in code (feathered left-to-right stitch reveal + settle, gold rule, tagline rise, sheen, zoom-and-fade exit) instead of the GIF; `splash_flaunze.gif` and `AppImages.splashAnimation` removed; `AppAnimations.splashIntro/Hold/Exit`. — `splash_gate.dart`, `app_animations.dart`, `app_images.dart`, CODE_GUIDE.
- **2026-11-16** — Server outage handling: ngrok's offline page (ERR_NGROK_3200, sent as 404) is now `ApiException(0, serverOffline)` (`isOffline`), so "route not built yet" 404 fallbacks no longer turn an outage into empty screens; Edit Profile's load error shows the reason (e.g. "The server is offline right now…") above Retry (`AccountLoad.message`). — `api_client.dart`, `account_widgets.dart`, `user_edit_profile_screen.dart` — `designer_positive_negative_test.dart`.
- **2026-11-16** — Fashion interests optional at setup but the server needs 1–6 on every `PUT /api/profile` ("Select 1–6 distinct valid fashion interests" blocked Edit Profile for customers who skipped): Edit Profile has a **Fashion Interests** field (multi-select sheet), `UserDetails.interests` read from `/api/profile` and sent on save; saving with none → clear message + the picker opens; setup without interests no longer stops on the server error (kept on the phone). — `user_account.dart` (`interestsNeededMessage`), `api_user_account_repository.dart`, `mock_user_account_repository.dart`, `user_edit_profile_screen.dart` — `test/api_profile_test.dart`.
- **2026-11-16** — UI clean-up from screenshots: Store Live screen without "What's Next?" cards and Pro Tip; Create Reel tools = Cover + Music only (Trim/Filters/Text removed); Home "Designers Near You" without 5/10/15 km chips (feed's default 15 km list, "N near you, nearest first"); Home top-right avatar shows initials (not a broken-image icon) when there is no photo and follows the session; designer My Profile bio = 3 lines + more/less (`ExpandableText`, new in `core/widgets`). — `store_live_screen.dart`, `reel_editor_screen.dart`, `user_home_screen.dart`, `my_profile_screen.dart`, `expandable_text.dart`.
- **2026-11-15** — Feed tab from `GET /api/stores/feed` (live): photo posts nearest first from the customer position (GPS, else city centre), one request (limit 50) fills every chip — For You as sent, Following = followed stores, Trending = most liked, Bridal/Festive/Casual = hashtag or store category; post header shows `timeAgo · distanceText`; likes (feed + store Post tab) go to `/api/stores/{designerId}/posts/{id}/like`. `FeedPost.distanceText/category` added. Saves/reports still phone-only (no route). — `api_feed_repository.dart`, `feed_models.dart`, `feed_post_card.dart` — `test/posts_feed_test.dart`.
- **2026-11-15** — Profile → **Following** section (store photos + names, count, See all → Following page; reloads when a follow changes anywhere). Follow in the API build now really calls `PUT` / `DELETE /api/stores/{id}/follow` (was in-memory mock). Followed list: `GET /api/profile/following` once the backend adds it; until then stores followed on this phone (`FollowedIdsStore`, per account) checked with `/social` `followedByMe` and named from `/api/stores/{id}`. `FollowRepository.loadFollowedStores()`, `FollowedDesigner.name/category`, Following page shows name + category. user_profile golden updated. — `api_follow_repository.dart`, `following_section.dart`, `follow_store.dart`, `following_screen.dart`, `profile_screen.dart`, `services.dart` — `test/following_test.dart`.
- **2026-11-15** — Reels tab (all designers) now from `GET /api/stores/reels` (live): nearest store first from the customer position (GPS, else city centre), `page`/`limit` 20 with `pagination.hasMore`; reel shows the server's `distanceText` after the handle; likes go to `/api/stores/{designerId}/posts/{id}/like`. `Reel.distanceText` added. — `api_reel_repository.dart`, `reel.dart`, `reel_view.dart` — `test/reels_feed_test.dart`.
- **2026-11-15** — Designer dashboard slider auto-advances every 5 s (loops; a swipe by hand restarts the wait), like the customer Home slider. — `designer_dashboard_screen.dart` (`_PromoCarouselState`) — `test/designer_panel_test.dart`.
- **2026-11-15** — Backend sent its store contract (public `services` / `portfolio` in `GET /api/stores/{id}`, `/services`, `/portfolio`, image files `/api/stores/{id}/services/images/{imageId}` and `/portfolio/images/{imageId}`, no login). App matched: service image path, `portfolioCategories`, `publicUrl`. Not live on the server yet when checked. — `public_store_lists.dart` — `test/public_store_test.dart`.
- **2026-11-15** — Customer store/Home bugs (screenshots, store 19): Home card's Verified badge was hard-coded (now `DesignerSummary.isVerified`, from the server's `isVerified`); "0.0 (0 reviews)" hidden until a store has reviews; store page no longer says "Closed Today" when the server sends no hours; distance = customer position (GPS, else city centre) → studio pin (`CustomerPosition` in `core/location`, shared with nearby); Get Directions shows only known parts (no "0.0 km · ~ 0 min drive"). — `customer_position.dart`, `api_designer_repository.dart`, `store_tab.dart`, `designer_profile_screen.dart`, `home_cards.dart`, `discovery_models.dart`, discovery repos — `test/public_store_test.dart`, `test/nearby_stores_test.dart`.
- **2026-11-15** — Customer store page: New Arrivals + Collection read via `PublicStoreLists` (from `GET /api/stores/{id}`, else `/api/stores/{id}/services` and `/portfolio`; image id → `/api/stores/{id}/service-images|portfolio/images/{imageId}`); also used by the Collection gallery (`ApiPortfolioRepository`). Server routes not built yet (404); designer routes answer 403 to customers. — `public_store_lists.dart`, `api_designer_repository.dart`, `api_portfolio_repository.dart`, BACKEND_GUIDE — `test/public_store_test.dart`.
- **2026-11-15** — Customer store page showed only name/tagline/logo/area: the app read `bannerUrl` (server sends `profileBannerUrl`), ignored `personalInfo` and never asked `/posts` or `/social` for other stores. Now reads banner, bio, About the Designer (displayName, profession, years), facebook/pinterest/other/website links, reels + post count (`/api/stores/{id}/posts`), followers (`/social`). New Arrivals / Collection still need the backend. — `api_designer_repository.dart` (`_publicStore`), BACKEND_GUIDE, STORE_FEED_GUIDE — `test/public_store_test.dart`.
- **2026-11-14** — Nearby stores (`GET /api/stores/nearby`, live): `DiscoveryRepository.loadNearby(city, radiusKm)`; Home "Designers Near You" has 5 / 10 / 15 km chips (default 15, nearest first, card shows server `distanceText`); position = GPS, else the chosen city's centre geocoded on the phone; search uses this route while `/api/designers` is 404; Filters distances = 5/10/15. `DesignerSummary.distanceText` added. user_home golden updated. Backend issue: a store with setup not complete (designer 19) is listed. — `api_discovery_repository.dart`, `mock_discovery_repository.dart`, `discovery_repository.dart`, `discovery_models.dart`, `user_home_screen.dart`, `home_cards.dart`, BACKEND_GUIDE, STORE_FEED_GUIDE — `test/nearby_stores_test.dart`.
- **2026-11-14** — Designer sign-up v2: required **Location** field (GPS place name via "Use my current location", or typed) + read-only **Latitude / Longitude** fields (`PinFields`; typed place geocoded after a pause); body = backend guide (no `phoneNumber`; `location`, `latitude`, `longitude` always sent when found); retry drops lat/lng → location → confirmPassword on "Only designer signup fields are allowed" (server accepted the new fields as of 2026-11-14 evening). Gmail-only emails. Sign-up details kept on the phone (`SignupDetailsStore`) prefill store setup Basic Info (+ server `GET /api/designer/setup/basic-info`); Basic Info has "Use my current location" + PinFields; publish saves the pin as store location. Reel picker refuses non-MP4/WebM or > 10 MB. — `designer_signup_screen.dart`, `api_designer_auth_repository.dart`, `designer_auth_repository.dart`, `signup_details_store.dart`, `store_basic_info_screen.dart`, `store_preview_screen.dart`, `api_store_setup_repository.dart`, `store_location/*` (`pin_fields.dart`, `use_current_location_button.dart`), `device_location.dart` (`coordinatesOf`), `media_picker.dart`, `reel_editor_screen.dart` — `test/signup_prefill_test.dart`, `api_auth_test`, `designer_content_test`.
- **2026-11-14** — Designer dashboard slider + tip from `GET /api/designer-slides` and `/api/designer-slides/tip` (`buttonOpens` label → action; new actions `portfolio`, `bookings`). Bottom-gap fix: `designerNavClearance` and `SimplePage` no longer add the nav bar twice (shell `extendBody` already counts it). — `api_designer_dashboard_repository.dart`, `designer_dashboard.dart`, `designer_dashboard_screen.dart`, `designer_load_states.dart`, `simple_page.dart` — `test/api_designer_dashboard_test.dart`.
- **2026-11-13/14** — Icons switched to Iconscout Unicons (CDN, `assets/icons/unicons/`; crown/scissors/shirt/hearts stay Lucide). Labels: Portfolio → "Collection", Collection(s) → "New Arrival(s)" on screen only. — `app_icons.dart`, presentation strings, goldens.

- **2026-11-14** — Max 10 New Arrivals per store (drafts + hidden count): `maxStoreServices`, `ServiceLimitException`; Manage New Arrivals shows "N of 10 added" and blocks New at 10; store setup stops at 10 forms; mock refuses the 11th. — `designer_service.dart`, `mock_designer_service_repository.dart`, `manage_services_screen.dart`, `service_form_screen.dart`, `store_services_screen.dart`, CODE_GUIDE, BACKEND_GUIDE — `test/service_limit_test.dart`, services/designer tools tests pass.
- **2026-11-14** — New brand: wordmark (`logo_flaunze.png` + light version), app icon (all Android mipmaps + iOS AppIcon sizes, also the Android 12 splash icon) and the opening animation `splash_flaunze.gif` (needle → stitched word → pin drop) rebuilt from the new logo files with `tool/make_brand.py`. `AppLogo.aspectRatio` = 812/397. 4 goldens updated (logo in headers). — `assets/images/*`, `android/.../mipmap-*`, `ios/.../AppIcon.appiconset`, `app_logo.dart`, `tool/make_brand.py` — goldens, widget_test pass.
- **2026-11-14** — Legal documents: customer and designer Terms & Conditions + Privacy Policy (from the 4 approved PDFs) bundled in `legal_texts.dart`; `LegalDoc` gained `designerTerms` / `designerPrivacy` (`/legal/designer-terms|privacy`). Links: customer sign-up (now tappable) + Data & Privacy → customer docs; designer sign-up + My Profile (2 new menu rows) → designer docs. — `features/legal/*`, `app_routes.dart`, `signup_screen.dart`, `designer_signup_screen.dart`, `my_profile_screen.dart` — `test/legal_documents_test.dart`, route sweeps, goldens pass.
- **2026-11-14** — City picker (Home/search location popup): cities come only from the backend list; the search box just filters it, free-typed cities can't be chosen; Retry on load error. `ApiUserAccountRepository.loadCities` has no fallback list now. Edit Profile retries the list on tap. — `location_picker_sheet.dart`, `api_user_account_repository.dart`, `user_edit_profile_screen.dart`, CODE_GUIDE, BACKEND_GUIDE — `test/location_picker_test.dart`, `test/api_location_test.dart` (its two Home tests now pick the `/api/home` request, since Home also asks `/api/home-slides`). Full suite: 3 failures outside this work (designer sign-up ×2, `store_setup_draft_store_test`; the last one also fails on the last commit).
- **2026-11-14** — Created this file + `CLAUDE.md` so every agent session loads and updates it.
- **2026-11-14 (uncommitted)** — Collection Highlights: one tile per category (cover = first photo), tap opens that category's gallery; new `ApiPortfolioRepository` registered in `Services.api()`. Home slider read from `GET /api/home-slides` when `/api/home` has no slides. — `lib/features/user/portfolio/data/api_portfolio_repository.dart`, `api_designer_repository.dart`, `api_discovery_repository.dart`, `services.dart` — `test/api_designer_repository_test.dart`, `test/home_api_test.dart`.
- Earlier (from git): `48d469a` change icons · `ae04114` fix UI boxes · `7f5127d` designer fix · `a3fdb04` routes + explore by style · `439b3c5` API fix · `64a5102` designer store bug · `496ef39` mock data in production · `f91903a` coupon QR + designer redeem · `f072383` location · `2fe4776` API integration · `3ae9222` booking disabled.
