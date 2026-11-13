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
```

Test logins (mock): `user@designhub.test` / `User@1234`, `designer@designhub.test` / `Designer@1234`, `pending@designhub.test` / `Designer@1234`.

## 5. Current state (keep this up to date)

- Mock mode: all screens on both sides work on mock data.
- API mode: auth, session, profile, store setup, designer store/collections/portfolio/posts/reels, home feed, home slider are connected. Full list of connected vs missing endpoints: BACKEND_GUIDE §2.1.
- Booking: built but hidden (feature flag off).

## 6. Open items / next steps

- Backend must serve `GET /api/cities` (the city picker has no built-in list in the API build).
- Public store portfolio waits for `GET /api/stores/{id}` → `portfolio` (empty until the backend adds it).
- Search (`/api/designers`, `/api/search/suggestions`) falls back to mock while those routes 404.
- Old TODOs: CODE_GUIDE §5 (Decisions & TODOs).

## 7. Work log (newest first)

Format: `YYYY-MM-DD — what changed — main files — tests`.

- **2026-11-14** — New brand: wordmark (`logo_flaunze.png` + light version), app icon (all Android mipmaps + iOS AppIcon sizes, also the Android 12 splash icon) and the opening animation `splash_flaunze.gif` (needle → stitched word → pin drop) rebuilt from the new logo files with `tool/make_brand.py`. `AppLogo.aspectRatio` = 812/397. 4 goldens updated (logo in headers). — `assets/images/*`, `android/.../mipmap-*`, `ios/.../AppIcon.appiconset`, `app_logo.dart`, `tool/make_brand.py` — goldens, widget_test pass.
- **2026-11-14** — Legal documents: customer and designer Terms & Conditions + Privacy Policy (from the 4 approved PDFs) bundled in `legal_texts.dart`; `LegalDoc` gained `designerTerms` / `designerPrivacy` (`/legal/designer-terms|privacy`). Links: customer sign-up (now tappable) + Data & Privacy → customer docs; designer sign-up + My Profile (2 new menu rows) → designer docs. — `features/legal/*`, `app_routes.dart`, `signup_screen.dart`, `designer_signup_screen.dart`, `my_profile_screen.dart` — `test/legal_documents_test.dart`, route sweeps, goldens pass.
- **2026-11-14** — City picker (Home/search location popup): cities come only from the backend list; the search box just filters it, free-typed cities can't be chosen; Retry on load error. `ApiUserAccountRepository.loadCities` has no fallback list now. Edit Profile retries the list on tap. — `location_picker_sheet.dart`, `api_user_account_repository.dart`, `user_edit_profile_screen.dart`, CODE_GUIDE, BACKEND_GUIDE — `test/location_picker_test.dart`, `test/api_location_test.dart` (its two Home tests now pick the `/api/home` request, since Home also asks `/api/home-slides`). Full suite: 3 failures outside this work (designer sign-up ×2, `store_setup_draft_store_test`; the last one also fails on the last commit).
- **2026-11-14** — Created this file + `CLAUDE.md` so every agent session loads and updates it.
- **2026-11-14 (uncommitted)** — Collection Highlights: one tile per category (cover = first photo), tap opens that category's gallery; new `ApiPortfolioRepository` registered in `Services.api()`. Home slider read from `GET /api/home-slides` when `/api/home` has no slides. — `lib/features/user/portfolio/data/api_portfolio_repository.dart`, `api_designer_repository.dart`, `api_discovery_repository.dart`, `services.dart` — `test/api_designer_repository_test.dart`, `test/home_api_test.dart`.
- Earlier (from git): `48d469a` change icons · `ae04114` fix UI boxes · `7f5127d` designer fix · `a3fdb04` routes + explore by style · `439b3c5` API fix · `64a5102` designer store bug · `496ef39` mock data in production · `f91903a` coupon QR + designer redeem · `f072383` location · `2fe4776` API integration · `3ae9222` booking disabled.
