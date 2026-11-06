# CODE_GUIDE.md — Reference for the Design Hub code

Updated every time a screen or page is built. Requirements: `PRD (1).md`.
Figma file: `T22MiT8f6BNzsAymB8sIKO` (designer_website).
Connecting the real API: see [BACKEND_GUIDE.md](BACKEND_GUIDE.md).

---

## 0. Test logins (mock mode) — use these, so everyone tests the same data

| Side | Email | Password | Signs in as |
|---|---|---|---|
| User (customer) | `user@designhub.test` | `User@1234` | Rohan Kumar, Bangalore |
| Designer | `designer@designhub.test` | `Designer@1234` | Aarna Mehta, owner of the **Aarna Couture** store |

- Defined once in `lib/core/mock/mock_accounts.dart`. Both login screens show a "Test account (tap to fill)" box in mock mode (`DemoLoginHint`, hidden when `USE_MOCK_DATA=false`).
- `MockAuthRepository.login` accepts only these; a wrong password says "Incorrect email or password.", and a customer account on the designer login (or the other way) is refused with a message. User sign-up starts a *pending* sign-up and "emails" a code (an email already in use is refused); the customer is created and signed in only after `verifySignupOtp`. Mock code: any 6 digits except `000000`. `MockAuthRepository.reset()` / `.clock` for tests.
- **One designer everywhere**: the designer account owns `MockBackend.signedInDesignerId` (`aarna-couture`). The shell header (`MockDesignerAccountRepository`), My Profile (`MockDesignerProfileRepository`: owner details from the account, brand name / bio / city from the store), the dashboard, own store, posts and reels all read that one store via `MockBackend.currentDesignerId`. Saving My Profile renames the store for customers too (`MockBackend.updateDesigner`).
- **App start / icon:**
  - Native launch screens (Android `launch_background`, Android 12+ `values-v31/styles.xml`, iOS `LaunchScreen.storyboard`) use `AppColors.splashBackground` (#FEFCFF). Android 12+ shows the emblem on it.
  - `SplashGate` (`core/widgets/splash_gate.dart`, wrapped around the router in `DesignHubApp`) then plays `assets/images/splash_flaunze.gif` once. The GIF's loop block was removed, so it holds the full logo. It holds for `AppAnimations.splashHold`, fades over `splashFade` and shows the first page, which is loading underneath. A tap skips it; with reduced motion it shows briefly without the fade. `DesignHubApp(showSplash: false)` in tests.
  - The app icon is the round Flaunze emblem:
    - Android legacy and round icons: `mipmap-*/ic_launcher(_round).png`.
    - Android 8+ adaptive icon: `mipmap-anydpi-v26`, with foreground `ic_launcher_foreground.png` (emblem at 60 % of the canvas, inside the 66 % safe zone, so launcher masks never cut the ring) on `@color/ic_launcher_background` #FCFAF3.
    - iOS: every size in `AppIcon.appiconset`, on cream, since iOS icons cannot be transparent.
  - To change them, replace the source images and regenerate all sizes.
- **Session** (`lib/core/session/session.dart`): `Session.signIn(user)` on login / sign-up, `Session.signOut()` on Log out (user Profile tab, designer My Profile → Log Out) and Delete Account. Screens read `Session.firstName`, `city`, `avatarUrl` (it replaced `MockSession`). **Stays signed in until logout:** `Session.store` (`SecureSessionStore` in the app, `MemorySessionStore` in tests) saves the profile and tokens encrypted. `main()` calls `Session.restore()` before the first screen, so a saved login opens on Home and Welcome is skipped. `AuthRepository.resumeSession` then confirms it with the server in the background. Sign-out wipes the storage, the image caches and `Services.instance` (`Session.signOutHooks`). Details and the backend steps: BACKEND_GUIDE §12.2. **Release builds:** R8 shrinks Android code and strips plugin methods that Dart calls over JNI. That once made `shared_preferences` throw `NoSuchMethodError` on start and logged everyone out. `android/app/proguard-rules.pro` (wired in `build.gradle.kts`) keeps those plugins. The reinstall check (`SharedPreferences` flag) runs on iOS only, and never throws. A storage error no longer wipes the saved login; only undecodable data is cleared. Always test login persistence on a `flutter build apk --release` build, not only in debug.
- **Route guard** (`lib/app/router/auth_guard.dart`, `GoRouter.redirect`): signed out → the right login; a designer can't open customer pages and a customer can't open designer pages; designer onboarding (verification, store setup, store live) and the shared store posts / reels / portfolio pages are allowed. Tests that open a route directly sign in first with `test/support/test_session.dart` (`signInFor(location)`).

## 1. Architecture at a glance

Feature-first Flutter app. Each feature has three layers:

```
features/<feature>/
  domain/        # entities + repository interface
  data/          # Mock…Repository (not needed yet — auth is UI only)
  presentation/  # screens, widgets, providers
```

Data flow: `Screen → Repository (interface) → Mock…Repository` today, `→ Api…Repository` later. Which one is used is decided in ONE place, `lib/app/di/services.dart` (see "Data architecture" below).
Right now the auth screens are UI only: local `StatefulWidget` state, no repositories yet.

Navigation: `go_router` (`lib/app/router/`). Data is passed between screens via `extra`.

Fonts (bundled, variable fonts in `assets/google_fonts/`):
- **Playfair Display** → logo + main headings → `AppText.heading(...)`
- **Montserrat** → buttons, navigation, body text → `AppText.body(...)`

Design uses Geist/Inter/Instrument Serif in places; per your instruction everything is mapped to the two fonts above.

## 2. Folder map: ONE app, TWO sections (user + designer)

The same app is used by users and designers; who is signed in is decided on the **role screen** (`UserRole`, stored in `MockSession.role`). The code is split so you always know where a screen lives:

```
lib/
  app/        router (all routes), theme (colours, text styles)
  core/       used by BOTH sections: widgets, config, constants, mock helpers, utils, session
  features/
    auth/         SHARED onboarding: welcome, role selection, forgot-password/OTP/reset flow, auth repository
    user/         everything only a USER sees
      auth/         user login, signup, profile setup, account created
      shell/        user bottom navigation bar (UserShell, UserBottomNav)
      discovery/    user home feed
      bookings/     user bookings tab
      profile/      user profile tab
    designer/     everything only a DESIGNER sees
      auth/         designer login, sign up, verification status
      catalog/      lists the designer forms pick from (categories, experience, delivery times)
      common/       widgets used by several designer screens (DesignerField)
      store_setup/  store setup wizard: basic info → services → portfolio → preview → store live
      shell/        designer bottom nav (DesignerShell, DesignerBottomNav), header (DesignerTopBar), signed-in DesignerAccount
      dashboard/    designer home tab
      bookings/     booking history tab + booking details
      services/     manage services tab
      profile/      profile tab (My Profile) + edit profile
      account/      account settings: notifications, change password, delete account, account deleted
      support/      help & support: contact support, FAQ list, article pop-up
```

**Rule when you send a design:** you tell me "user screen" or "designer screen".
- User screen → `lib/features/user/<feature>/...`
- Designer screen → `lib/features/designer/<feature>/...`
- Used by both (e.g. a dialog, the logo, password recovery) → `lib/core/` or `lib/features/auth/`.
Each feature keeps the same three layers: `domain/` (models + repository interface), `data/` (mock → real), `presentation/` (screens, widgets).

Role flow: Welcome → Role selection (`MockSession.role` set) → `AppRoutes.loginFor(role)` = `/login` (user) or `/designer/login` (designer). Forgot-password / OTP / reset are shared and return to the correct login with `AppRoutes.loginFor(MockSession.role)`. Designer login success → `/designer/home` (designer dashboard, inside the designer shell).

Designer journey: **Login ⇄ Sign up** → **Verification** (under review / approved) → **Store setup 1 Basic info → 2 Services → 3 Portfolio → 4 Preview → Publish** → **Store is Live** → **designer panel** (Home · Bookings · Services · Portfolio · Profile).

| Path | Purpose |
|---|---|
| `lib/main.dart` | Entry point, `MaterialApp.router` |
| `lib/app/theme/` | `app_colors.dart`, `app_text_styles.dart` (`AppText.heading/body`), `app_theme.dart` |
| `lib/app/router/` | `app_routes.dart` (path constants, `loginFor(role)`), `app_router.dart` (all routes, grouped Auth / Designer / User) |
| `lib/core/session/user_role.dart` | `UserRole { user, designer }` |
| `lib/core/mock/` | `fake_delay.dart`, `mock_session.dart` (temporary signed-in user + role) |
| `lib/core/config/auth_config.dart` | OTP length, resend seconds, min password length |
| `lib/core/constants/app_icons.dart` | `AppIcons.*` paths |
| `lib/core/utils/formatters.dart` | Number/date/currency text from raw backend values |
| `lib/core/widgets/` | `app_logo`, `app_button`, `app_icon`, `app_image`, `fit_scroll`, `confirm_dialog`, `notification_bell`, `coming_soon_screen` |
| `lib/features/auth/` | Shared auth: `welcome`, `role_selection`, `forgot_password`, `verify_otp`, `reset_password`, `AuthRepository` + `MockAuthRepository`, widgets (`auth_decorations`, `auth_form_widgets`, `recovery_widgets`) |
| `lib/features/user/…` | User section (see tree) |
| `lib/features/designer/…` | Designer section (see tree) |
| `assets/icons/lucide/` | Icon set: Lucide SVGs from the jsDelivr CDN  |
| `assets/icons/` | Decorative Figma art only (leaves, gold lines, sparkles, welcome overlay) |
| `assets/images/` | Brand art only: logo, line-art illustrations, profile header texture (see “Images” below); listed in `AppImages`. No photos are bundled. |

## 3. Auth / onboarding screens (shared + user + designer)

Flow: **Welcome → Role (step 1) → Login (step 2) ⇄ Signup (step 3) → Verify email code (step 3) → Profile setup (step 4) → Account created**

| Route | Screen file | Figma node |
|---|---|---|
| `/` | `welcome_screen.dart` — `WelcomeScreen` | 82:243 |
| `/role` | `role_selection_screen.dart` — `RoleSelectionScreen` | 62:7 |
| `/login` | `features/user/auth/.../login_screen.dart` — `LoginScreen` (USER) | 62:170 |
| `/designer/login` | `features/designer/auth/.../designer_login_screen.dart` — `DesignerLoginScreen` (DESIGNER) | 256:1265 |
| `/designer/signup` | `designer_signup_screen.dart` — `DesignerSignupScreen` (DESIGNER) | 55:1241 |
| `/designer/verification` | `verification_screen.dart` — `VerificationScreen` (DESIGNER, under review + approved) | 256:1359, 360:443 |
| `/designer/store-setup/basic-info` | `store_basic_info_screen.dart` — `StoreBasicInfoScreen` (DESIGNER) | 55:1696 |
| `/designer/store-setup/services` | `store_services_screen.dart` — `StoreServicesScreen` (DESIGNER) | 55:1824 |
| `/designer/store-setup/portfolio` | `store_portfolio_screen.dart` — `StorePortfolioScreen` (DESIGNER) | 56:4 |
| `/designer/store-setup/preview` | `store_preview_screen.dart` — `StorePreviewScreen` (DESIGNER) | 56:153 |
| `/designer/store-live` | `store_live_screen.dart` — `StoreLiveScreen` (DESIGNER) | 256:1482 |
| `/signup` | `signup_screen.dart` — `SignupScreen` | 62:182 |
| `/signup/verify` | `signup_otp_screen.dart` — `SignupOtpScreen` (extra: `SignupChallenge`; a deep link without it redirects to `/signup`) | — |
| `/profile-setup` | `profile_setup_screen.dart` — `ProfileSetupScreen` | 49:115 |
| `/success` | `account_created_screen.dart` — `AccountCreatedScreen` | 537:299 |
| `/forgot-password` | `forgot_password_screen.dart` — `ForgotPasswordScreen` | 261:472 |
| `/verify-otp` | `verify_otp_screen.dart` — `VerifyOtpScreen` | 261:531 |
| `/reset-password` | `reset_password_screen.dart` — `ResetPasswordScreen` | 261:594 |

### Designer login (DESIGNER) — Figma 256:1265
`DesignerLoginScreen` reuses the shared `RecoveryScaffold` (back link, scroll) with its own backdrop (`_DesignerBackdrop`: stationery moodboard top right, `AuthWaveFooter`) and `RecoveryField` (icon in a circle, 40 px). Validates email format + non-empty password, calls `AuthRepository.login(role: designer)` with a loading spinner, shows `AuthException` text on the form, then goes to `/designer/home`. Forgot Password → shared recovery flow. "Sign Up" is a `TODO(confirm)` snackbar until the designer sign-up is designed. Same single `AppLogo` as everywhere. Tests: `test/designer_login_test.dart`.

### Designer sign up (DESIGNER) — Figma 55:1241
`DesignerSignupScreen`: 8 fields via `DesignerField` (preset `DesignerFieldStyle.signup`), category is a picker (`showOptionPicker`, options from `DesignerCatalogRepository`). Validation (`_validate`): name, email format, password ≥ `AuthConfig.minPasswordLength`, match, brand, category, GST (`DesignerConfig.gstPattern`, **required — Figma shows no "(Optional)", marked `TODO(confirm)`**), address, terms checkbox. Submit → `DesignerAuthRepository.register(DesignerRegistration)` with spinner (`AppButton.loading`); `AuthException` text shown on the form; success → `/designer/verification`.

### Verification (DESIGNER) — Figma 256:1359 (under review) + 360:443 (approved)
One screen, two states. `VerificationScreen` loads `VerificationStatus` from `DesignerAuthRepository.loadVerificationStatus()` (loading / error+Retry / data). The three steps are derived from the status: under review → done, current (clock), locked (house); approved → all done. Button: under review "Check Status" (no arrow) → `_checkStatus()` re-calls `loadVerificationStatus()` with the button spinner; approved → the page switches in place to the approved state, still under review → snackbar, error → snackbar. Approved "Set Up Your Store" (→ store setup). The headline reads "Verification Submitted!" in both Figma frames, kept as designed. The wave scrolls with the page. Mock: `MockDesignerAuthRepository(status: …, approveOnRecheck: true)` — first call returns `status`, every later call returns approved so the flow can be tried.

### Store setup (DESIGNER) — Figma 55:1696 (basic info) + 55:1824 (services)
- Shared pieces in `store_setup/presentation/widgets/store_setup_widgets.dart`: `StoreSetupLook` (two presets, because the two Figma frames differ in sizes/greens), `StoreSetupHeader` (back, logo, title, subtitle, stepper) and `StoreStepper` (done = tick, current = filled number, later = pale; connector is dark only before the current step).
- Data moves forward as an immutable `StoreSetupDraft` (`store_setup_models.dart`) passed with `context.push(..., extra: draft)`; Back/Previous use `pop`, so each screen keeps what was typed.
- **The form is never lost** (`store_setup/data/store_setup_draft_store.dart`, `StoreSetupDraftStore`): every step fills itself from it and writes each change back (Basic Info `StoreBasicInfo`, Collections `ServiceFormValues` as typed, Portfolio `PortfolioDraft`). So Previous → Next keeps a step, and it is saved on the phone (text in `SharedPreferences` under `storeSetupDraft.<userId>`, photos as files in the app-support folder; web keeps text only), so an app restart, or Android closing the app while the gallery is open, puts it back (`restore()` on Basic Info). Cleared after Publish and on sign-out. Tests: storage is off in `flutter_test_config.dart` and the draft is reset before every test; `test/store_setup_draft_store_test.dart` checks the save/restore.
- **Basic info**: brand (required), tagline (optional), category + experience (pickers from the catalog), **mobile number** (required, `+91` + 10 digits starting 6–9, `StoreBasicInfo.mobile`), studio address (optional). The mobile number is private: a lock note says only the team sees it for the store review; it is sent as `basicInfo.phoneNumber` and never shown on the preview or the store.
- **Collections**: a list of collection blocks, each with its own controllers (`_ServiceForm`). "Add Collection" appends a block, "Remove Collection" removes it (the last remaining one is cleared instead). **Same fields and rules as Add / Edit Collection** so a collection made here opens there unchanged: title (≤ `maxServiceTitle`), category (picker, starts as the store's category from step 1), description (live `n/500` counter, `maxServiceDescription`), Price From ≥ `minServicePrice` and Price Up To ≥ From (digits only), delivery time in **days** (1–`maxDeliveryDays`, sent as "N days"). Images: `MediaPicker` interface (`core/media`, real = `GalleryMediaPicker` using `image_picker`), up to `maxServiceImages`, each ≤ `maxImageBytes`, oversized ones are skipped with a message, thumbnails have a remove button, bytes are kept in memory so it works on mobile and web.
- Next on Services → Portfolio. No "Skip for now": setup must be finished.
- `StoreSetupLook` has four presets (`basic`, `services`, `portfolio`, `preview`). Portfolio/preview put the logo inline in the Back row (`AppLogo.inline()`, the same logo laid out horizontally) and use 32 px step circles. `StoreSetupFooterButton` is the shared Previous/Next button (with `loading`).
- **Portfolio (56:4)**: works like **Add New Portfolio**: one or more category blocks (`_CategoryForm`), each with a required **Category** name (≤ `maxPortfolioTitle`, the first starts as the store's category, names must differ) and its images (`PortfolioUploadZone` / `PortfolioImageGrid` / `pickPortfolioImages` from the portfolio feature, any number, ≤ 5 MB each). "Add Category" adds a block; "Remove Category" removes it (the last one is cleared). The portfolio is the designer's dresses and designs only: it is **not** used for the banner or the profile. Next needs a name and at least one image in every category. Saved as `StoreSetupDraft.portfolio` (`List<PortfolioDraft>`).
- **Preview (56:153)**: everything is built from the `StoreSetupDraft`: banner = plain colour (setup collects no banner; it is added on Edit Profile, never taken from portfolio or collection photos), monogram = brand initials, tagline / location / experience / category badges only when filled, service cards (first service image, price range, `Formatters.days` delivery), portfolio as one card per category (first image, name, "n Photos"), as on My Portfolio. "View All" only shows when there are more items than fit (`TODO(confirm)` target). "Edit Details" pops back to step 1 with all fields kept. "Publish Store" → `StoreSetupRepository.publish(draft)` (mock: `MockStoreSetupRepository`, `simulateError`) with spinner → `/designer/store-live`; failure shows a snackbar. The Figma "about" paragraph is not shown because no step collects that text yet (`TODO(confirm)`).
- **Store Live (256:1482)**: success hero (static brand photo `store_live_hero.png`), "View My Store" (`TODO(confirm)`: public store page not designed), "Go to Designer Dashboard" → `/designer/home`, three "What's Next" cards and a Pro Tip (cards are `TODO(confirm)` until those designer screens exist). Script lines ("Design Your Tomorrow", "Good Design Finds People") use Playfair italic instead of Dancing Script. Figma typo "nowr eady" fixed to "now ready".
- Core additions: `core/config/designer_config.dart`, `core/widgets/option_picker.dart` (`showOptionPicker`), `core/widgets/dashed_border.dart`, `AppButton(loading:)`.
- Tests: `test/designer_onboarding_test.dart`, `test/store_publish_test.dart`.

### Welcome
Full-bleed photo + gradient overlay SVG (`welcome_overlay.svg`) + leaf + "Fashion Lives Here" label. Bottom column: `AppLogo.large()`, tagline text, gold gradient "Get Started" → `/role`.

### Role selection
`_RoleCard` ×2 in an `IntrinsicHeight` row (equal heights). `_role` state decides which card has the dark border. Continue passes the chosen `UserRole` to `/login` via `extra`.

### Login
- The User/Designer tab switch was removed to match the updated Figma. The role chosen on the role-selection screen is used to decide which login page opens (`/login` or `/designer/login`). `LoginScreen` is user-only now and always goes to `/home`.
- `LabeledField` ×2 (email, password with show/hide), forgot password, Log In (placeholder snackbar — no home screen yet), `OrDivider`, `GoogleButton`, link to signup.
- Hero illustration is `login_hero_crop.png` (cropped from the Figma image).

### Signup
`StackedField` ×4 (caption inside box), `AppCheckbox` for terms. `_signUp()` validates: name, email format, terms ticked, password ≥ `AuthConfig.minPasswordLength` with at least one letter and one number, passwords match. `AuthRepository.registerUser` only starts a pending sign-up and returns a `SignupChallenge` (email, name, code expiry, resends left); the screen pushes `/signup/verify` with it. The password is never passed on or stored on the phone.

### Verify email (sign-up code): `features/user/auth/presentation/screens/signup_otp_screen.dart`
- Six boxes (`OtpBoxes`, shared with the password-reset OTP in `auth/presentation/widgets/otp_boxes.dart`): one hidden digits-only field, so typing, paste and SMS / email autofill (`AutofillHints.oneTimeCode`) work. The boxes shrink on narrow phones. A full code submits by itself; the button cannot double-submit.
- Email shown masked (`maskEmail`: `r****n@example.com`), with "Wrong email? Change it" (back to the filled form).
- Limits in `AuthConfig` (the server enforces them; the screen explains them):
  - the code expires after `otpValidFor` (10 min), with a countdown;
  - `otpMaxAttempts` (5) wrong codes discard the sign-up, so only "Sign Up Again" is left;
  - "Resend code" waits `otpResendSeconds` (30 s), at most `otpMaxResends` (3) times, and a new code resets expiry and tries.
- Errors come from `OtpException` (`attemptsLeft`, `mustRestart`). A wrong code clears the boxes and buzzes. In mock mode a green "Test mode: no email is sent (tap to fill)" box (`DemoOtpHint`, next to `DemoLoginHint`) fills `MockAuthRepository.testCode` (123456) and submits it; it is hidden with the real backend. The boxes stay enabled while a code is being checked, so the keyboard stays open after a wrong code.
- On success: `Session.signIn(user)` → `/profile-setup` with `ProfileSetupArgs(name, email)`.

### Profile setup
- Name (editable, prefilled from signup), email (read-only + "Verified" badge), `_GenderOption` ×3, `_InterestChip` multi-select (`_selected` set), city picker (bottom sheet from `_cities`), marketing consent checkbox.
- Continue passes the first name to `/success`; Skip goes to `/success` with "there".

### Account created
`AppLogo.compact()`, `_SuccessTick` (circle + 4 sparkles), message with the user's name, banner photo, `_ActionCard` (Explore Designers button + 3 `_Feature` columns). Explore Designers is a placeholder snackbar until the home screen exists.

### Password recovery (Forgot → OTP → New password)
Entry: Login → "Forgot password?" (`context.push`, so Back returns to Login). Flow: **Forgot** (email) → **Verify OTP** → **Reset password** → snackbar + `/login`.
- `RecoveryScaffold` (`auth/widgets/recovery_widgets.dart`) is the shared frame: Back link, soft colour blobs, hanging leaf (`showLeaf`), sand glow (`topBlob`), bottom-right illustration, optional bottom-left tagline. It also holds `Eyebrow`, `RecoveryHeading`, `RecoveryButton` (spinner while busy, dimmed when `onPressed == null`), `BackToLoginLink`, `RecoveryField` (icon, optional circle, show/hide eye, inline error).
- Data: `AuthRepository` (domain) → `MockAuthRepository` (fake delay, `simulateError`; OTP `000000` is rejected, any other 6 digits passes). Screens catch `AuthException.message` and show it inline.
- Limits live in `core/config/auth_config.dart` (`otpLength`, `otpResendSeconds`, `minPasswordLength`).
- Forgot: validates email format, shows loading, passes the email to the OTP screen via `extra`.
- OTP: six boxes are drawn from **one invisible TextField** (`_OtpBoxes`), so typing, delete, paste and SMS autofill (`oneTimeCode`) all work; it auto-submits at 6 digits. Countdown (`Timer.periodic`) shows "00:30 Resend in"; at 0 the block disappears and "Resend OTP" becomes active (re-requests and restarts the timer). The email shown is the one passed in, never hard-coded.
- Reset: validates `minPasswordLength` and match, show/hide on both fields, calls `resetPassword`.
- The Figma "Fashion Begins with You" tagline uses Dancing Script; to keep to the two app fonts it is Playfair italic (`_Tagline`).
- Tests: `test/recovery_flow_test.dart`.

## 3b. Designer panel (after setup) — DESIGNER

| Route | Screen | Figma |
|---|---|---|
| `/designer/home` | `dashboard/.../designer_dashboard_screen.dart` — `DesignerDashboardScreen` | 680:54 |
| `/designer/home/booking/:id` | `BookingDetailsScreen` opened from the dashboard (Back → dashboard) | 125:5 |
| `/designer/bookings` | `bookings/.../booking_history_screen.dart` — `BookingHistoryScreen` | 124:2032 |
| `/designer/bookings/:id` | `bookings/.../booking_details_screen.dart` — `BookingDetailsScreen` | 125:5 |
| `/designer/services` | `services/.../manage_services_screen.dart` — `ManageServicesScreen` | 125:481 |
| `/designer/profile` | `profile/.../my_profile_screen.dart` — `MyProfileScreen` | 104:4 |
| `/designer/profile/edit` | `profile/.../edit_profile_screen.dart` — `EditProfileScreen` (sub-route of the Profile tab, nav bar stays) | 124:5 |
| `/designer/profile/notifications` | `account/.../notification_settings_screen.dart` — `NotificationSettingsScreen` | 124:640 |
| `/designer/profile/password` | `account/.../change_password_screen.dart` — `ChangePasswordScreen` | 124:891 |
| `/designer/profile/delete` | `account/.../delete_account_screen.dart` — `DeleteAccountScreen` | 124:1070 |
| `/designer/account-deleted` | `account/.../account_deleted_screen.dart` — `AccountDeletedScreen` (outside the shell, no nav) | 124:1250 |
| `/designer/profile/support` | `support/.../contact_support_screen.dart` — `ContactSupportScreen` | 125:1524 |
| `/designer/profile/support/faqs[?topic=id]` | `support/.../faq_list_screen.dart` — `FaqListScreen` (not in Figma, `TODO(confirm)`) | — |
| (dialog) | `support/.../article_sheet.dart` — `showArticle(context, id)` → `ArticleDialog` | 125:1324 |
| `/designer/portfolio` | `ComingSoonScreen` until designed | — |

**Shell.** `DesignerShell` (`shell/presentation/screens/`) is the builder of a second `StatefulShellRoute.indexedStack` in `app_router.dart`; branch order = `DesignerTab` enum (Home, Bookings, Services, Portfolio, Profile). It loads the signed-in `DesignerAccount` (name, avatar URL, unread count) once from `DesignerAccountRepository` → `MockDesignerAccountRepository` and hands it down with `DesignerAccountScope`, so every page header (`DesignerTopBar`: logo or Back link + bell + avatar) shows the same backend values without loading them again. Pages pad their bottom with `designerNavClearance(context)`. Loading / error / empty use `DesignerLoading` and `DesignerMessage` (`designer/common/.../designer_load_states.dart`); unbuilt actions use `showDesignerComingSoon` (`TODO(confirm)`).
- **Nav decision (`TODO(confirm)`):** the dashboard frame (680:54) shows 4 tabs (Home, Bookings, Analytics, Store); the other three frames show 5 (Home, Bookings, Services, Portfolio, Profile). The 5-tab bar is used everywhere because Services needs a tab. To change it, edit `DesignerTab` and the branches together. Figma also highlights "Portfolio" on the Services and Booking details frames; the real current tab is highlighted instead.
- Booking details is registered under both the Home and Bookings branches, so Back returns to wherever it was opened from.

**Data (all mock repositories, swap for the backend without touching screens):**
- `DesignerDashboardRepository.loadDashboard()` → `DesignerDashboard { StoreOverview(name, tagline, bannerUrl), StoreStats(posts, reels, totalViews, followers), upcomingBookings }`. Stats are raw ints shown with `Formatters.compactCount` (128000 → "128K"). The mock takes the next 5 upcoming bookings from the shared booking fixtures.
- `DesignerBookingRepository`: `loadBookings()` (newest first), `loadStats()` (`BookingStats` totals come from the backend separately because the list may be paged; the mock counts its fixtures), `loadBooking(id)` (`null` → "no longer exists"). `DesignerBooking` holds raw `startAt`/`endAt`/`bookedAt`, `BookingMode` (studio visit / online), `DesignerBookingStatus` (confirmed = "Upcoming" in the list, "Confirmed" on details; completed; cancelled), and nullable client avatar/email/phone, address, special requests, people count, occasion. Rows on the details page hide when their value is missing.
- `DesignerServiceRepository`: `loadServices()`, `setActive(id, active:)`, `deleteService(id)`. `DesignerService` has raw `price` (→ `Formatters.rupees`), `deliveryDays` (→ `Formatters.days`), `category`, `ServiceStatus` (active / inactive / draft), nullable `imageUrl`.

**Dashboard (680:54, redesigned).** Top to bottom:
- Top bar: `AppLogo.inline(subtitle: 'Designer Panel')`, bell with a dot, avatar.
- Greeting "Hi {first name}," + "Let's create something beautiful today!", and a **Store Status** card (crown + "Verified", or clock + "Pending review" from `StoreOverview.isVerified`) that opens the owner store `/designer/store`. On narrow screens / large text the card drops under the greeting.
- Four stat tiles counted from the designer's store data (Posts → owner store Post tab, Reels → My Reels grid, Total Views, Followers).
- **Quick Actions** (Create Post filled, Create Reel, Manage Store → services tab, **My Availability** → `/designer/profile/availability`, View Analytics). "See All" opens an "All Actions" sheet with these plus Manage Bookings, Reviews, Store Coupons and Store Location. The sheet opens over the bottom bar (`useRootNavigator`), is at most 85 % of the screen tall and scrolls, so it never overflows on small phones or with large text. Create Post / Reel refresh the counts.
- Promo carousel (`DesignerDashboard.promos`, `DashboardPromo` + `DashboardAction`): admin content from the backend (title, text, picture, gold button). Swipe; dots bottom right.
- Upcoming Bookings (the next 3; no status chip; client name, service, date, time, Studio Visit / Online; tap → details; "View All" → Bookings tab, hidden when empty).
- **Total Bookings** card (`BookingTrend`: this month, % change against last month, mini bar chart of recent months with this month in gold; the mock counts this month from the booking fixtures and keeps earlier months as history).
- "Grow Your Designer Brand" tip card (`DesignerDashboard.tip`, Explore Tips → Help & Support).
- Pull to refresh. The bottom nav is unchanged (Home, Bookings, Services, Portfolio, Profile).

**Booking history (124:2032).** Filter chips (All / Upcoming / Completed / Cancelled) and the search box both work locally (search matches service or client name, `TODO(confirm)`: move to the backend when paged). Card → details. "Total Bookings" panel from `loadStats()`; the sentence uses the completed count. The panel scrolls at the end of the list instead of floating over it, and its fourth box says "Cancelled" (Figma: "Alerts"). The design shows completed badges in both green and grey; one style per status is used (completed = green). "View Calendar" is `TODO(confirm)`.

**Booking details (125:5).** Status badge + "Booked on …", subtitle follows the status, Client Information card ("Returning Client" tag only when true; the client's **mobile number** first, then email. Each is a 48 px tappable line with a Call / Email pill: Call opens the dialer and Email the mail app with the booking in the subject, through `ContactLauncher`, a screen parameter that tests replace. A row is hidden only if the backend sends no value. Every mock booking has a mobile number, because customers need one to book), Booking Details rows (service, date with weekday, time + duration, mode + address, special requests box, number of people, occasion). View Profile / Edit Notes are `TODO(confirm)`.

**Manage services (125:481).** Filter chip counts are counted from the loaded list. The switch is optimistic: it flips at once, calls `setActive`, and rolls back with a snackbar if that fails; drafts cannot be switched on. "…" opens a sheet (Edit `TODO(confirm)`, Delete → `showConfirmDialog` → `deleteService`). Add New Service / Edit / View are `TODO(confirm)`.

**Profile (104:4) + Edit profile (124:5).** `DesignerProfileRepository` → `MockDesignerProfileRepository`: `loadProfile()` and `saveProfile(profile, newAvatar:, newBanner:)` (the mock keeps changes in memory until restart; `reset()` for tests; the real one uploads the picked photos and returns their URLs; `ProfileException(message)` is shown on the form). `DesignerProfile` holds raw strings, `socialLinks` by `SocialNetwork` (only linked ones show as pills), picture URLs and banner text, `isVerified` (the VERIFIED badge only shows when true).
- Profile page: card (avatar, name, badge, profession, contact lines, bio, social pills), then the settings list. Rows are fixed app navigation (`_menu`), all `TODO(confirm)` snackbars; Edit Profile, Edit Links and the camera badge open the edit form, and the page reloads when you come back. Figma has two "Change Password" rows (one with the notification text); I kept one Change Password, one Notification Settings, and gave Help & Support its own subtitle (`TODO(confirm)`). Back goes to the dashboard (it is a tab).
- Edit form: `DesignerField` with the new `DesignerFieldStyle.editProfile`. Required: full name, display name, profession (picker; list from `DesignerCatalogRepository.loadProfessions()`), location, phone (≥10 digits), email (format), bio (live `n/500`, `DesignerConfig.profileBioMaxLength`). Website and the four social links are optional and must look like a link (https:// is added if missing). Errors clear as you type. Photos come from `MediaPicker` (one image, ≤5 MB else a message); the picked photo shows at once. The social tiles are editable inputs (the design shows them as text). Figma's 52 px tile height clips two lines, so it is a minimum height. The counter shows the real length (Figma's "137/500" does not match its own text).
- Social icons: YouTube/Facebook/Pinterest/Website marks are SVGs (YouTube replaced Instagram as a social link; brand colour `AppColors.youtube`) in `assets/icons/social/` (Lucide no longer ships brand icons), drawn with `SvgPicture` via `SocialBadge`. The Pinterest mark in the design is a circled ✕; kept as designed.
- Fonts: Figma uses Lora and Inter on the profile page; mapped to Playfair Display and Montserrat like everywhere else.

**Account settings (124:640, 124:891, 124:1070, 124:1250).** Opened from the My Profile rows (`_MenuItem.route`); all are sub-routes of the Profile tab so the nav bar stays. Data: `AccountSettingsRepository` → `MockAccountSettingsRepository` (`loadNotificationSettings`, `saveNotificationSettings`, `changePassword`, `deleteAccount`; `AccountException(message)` for user-safe errors; `reset()` for tests). Shared pieces in `account/presentation/widgets/settings_widgets.dart`: `SettingsHeader` (Back + optional centred `AppLogo.inline()`), `SettingsTitle`, `IconDot`, `SettingsSwitch` (44×24), `SettingsButton` (spinner; dimmed when `onPressed` is null), `popOr`.
- **Notifications:** `NotificationSettings` holds the three channels, three types and quiet hours (`quietFromMinutes`/`quietToMinutes` = minutes after midnight, shown with `Formatters.minutesOfDay`). Rows toggle on tap; the time boxes open `showTimePicker` and are dimmed and inactive while quiet hours are off. Save Settings saves everything at once (start = end is refused). Figma's own header logo (circle-x mark) is replaced by the single `AppLogo`.
- **Change password:** current required, new ≥ `AuthConfig.minPasswordLength` and different from current, confirm must match; show/hide on each field; "Sign me out from all other devices" is sent to the backend. Mock: current password `wrongpassword` is rejected (`MockAccountSettingsRepository.wrongPassword`), shown under that field. Success → snackbar + back. Contact Support is `TODO(confirm)`.
- **Delete account:** the "What will be deleted?" list is fixed product copy. The red button stays dimmed until the box is ticked **and** `DELETE` is typed (`DeleteAccountScreen.confirmWord`). Deactivate / Download Your Data are `TODO(confirm)`. Success → `context.go('/designer/account-deleted')` (`TODO(confirm)`: clear the real session there).
- **Account deleted:** not in the shell (the account is gone, so no designer nav) and back navigation is blocked; Figma has no way out, so a **Back to Welcome** button was added (`TODO(confirm)`). The illustration is built from shapes (circle, two clouds, Lucide user, check badge). The Parisienne script line uses Playfair italic.
- Core additions: `AppCheckbox(color:, fillColor:)`, `DesignerFieldStyle.password`, `Formatters.minutesOfDay`, Lucide `moon`, `megaphone`, `shield-user`, `shield-alert`, `headset`, `circle-pause`, `download`.
- Tests: `test/designer_account_settings_test.dart`.

**Help & Support (125:1524 + 125:1324).** All content is **managed by the admin panel**: phone number + label, support hours + note, support email, the "Helpful Information" checklist, the support topics (title, subtitle, icon key) and the articles (title, summary, last-updated date, steps, "Good to Know" tip). It comes from `SupportRepository` → `MockSupportRepository` (`loadSupportContent`, `loadArticles(topicId:)`, `loadArticle(id)` → `null` when removed, `sendArticleFeedback`). Nothing is written in the screens.
- Every section hides when the admin leaves it empty (no phone → no call card, empty checklist → no red card, no email → no "Still need help?", no featured articles → no "Related Articles").
- Topic icons: the admin picks a key (`calendar`, `store`, `grid`, `image`, `user`, `lock`, `bell`, `payment`, `star`); `supportTopicIcon()` maps it, and unknown keys show the help icon, so a new key never breaks the app.
- The number opens the phone dialer and **Contact Support** opens the mail app with the admin email (`ContactLauncher` in `core/utils/contact_launcher.dart`, real = `UrlContactLauncher` using `url_launcher`). With no dialer/mail app, the number/email is copied and a snackbar says so. Android `<queries>` for `tel`/`mailto` were added to the manifest.
- A topic row opens the FAQ list for that topic; "View All FAQs" opens all of them. The FAQ list (not designed) has a local search box. Tapping any article opens the pop-up card; Yes/No sends feedback once ("Thanks for your feedback!"); a failed send lets them answer again. Before an answer "Yes" is shown highlighted, as in the design.
- Entry points: My Profile → Help & Support, and Change Password → Contact Support.
- Figma's list row says "How do I Manage a booking?" while the article card says "manage"; the mock uses one title ("manage") for both.
- Tests: `test/designer_support_test.dart`.

**Assets.** Mock photos are real Unsplash photos in `MockMedia` (see “Images”). New Lucide icons: `users`, `phone`, `message-square`, `layers`, `ellipsis`, `circle-check`, `chart-no-axes-column`. New formatters: `dateMedium`, `dateWithWeekday`, `time`, `timeRangeShort`, `duration`, `timeRangeWithDuration`.

**Tests:** `test/designer_profile_test.dart` (profile page, edit → save → shows on the profile page, validation, failed save, oversize photo), `test/designer_panel_test.dart` (every designer route renders at 402×874, dashboard → details → back, error + Retry, history filter/search/totals, services counts, toggle, failed-toggle rollback, delete).

### Availability, Booking Calendar, Unavailable time (DESIGNER) — Figma 256:608, 124:1385, 124:1800 — `features/designer/availability/`
- **Model** (`domain/availability.dart`): `DesignerAvailability` = master switch `acceptingBookings`, a **weekly** schedule `days[1..7]` (`DaySchedule { isOpen, slots }`, `TimeWindow { start, end (minutes), capacity }`) and `BookingRules { advanceNoticeHours, urgentBookings }` (no time zone: everything is India Standard Time); `UnavailableBlock` = one blocked date (whole day or a time range) with a reason and note. Header numbers (`daysOpen`, `slotsPerWeek`, `clientSpots`) are getters, never stored. Repo: `DesignerAvailabilityRepository` (`Services.instance.designerAvailability`): `loadAvailability`, `saveAvailability`, `loadBlocks`, `addBlocks(UnavailableDraft)`, `removeBlock`.
- **One source with customer booking.** The mock stores it in `MockBackend.schedules[designerId]`; the customer's `MockAvailabilityRepository.loadSlots` reads the same schedule: one-hour slots inside the windows, none on a day off, a fully blocked date or when bookings are paused, blocked time ranges removed, and nothing sooner than the advance notice (same-day slots stay when urgent bookings are on). It takes a `now` clock for tests. Designers without a schedule fall back to store opening hours.
- **My Availability** (`my_availability_screen.dart`, `/designer/profile/availability`, opened from My Profile → Availability): accepting switch, three stat tiles, week bar (previous / next week, month label opens a date picker, Today), Mon–Sun tiles ("2 slots" / "Off", TODAY tag), the selected day's card (Open switch, slot cards with edit time / remove / clients stepper 1–20, Quick add presets Morning / Afternoon / Evening disabled when they would overlap, Add custom time slot via `pickTimeRange`), Booking rules (notice stepper over `BookingRules.noticeSteps`, urgent switch). **A day can hold any number of slots**; the only rule is no overlap. The custom-slot sheet opens on the first free hour and names the slot it would overlap instead of failing after closing. Edits stay on the page; the pinned button goes Save changes → Saving… → All changes saved; leaving with unsaved changes asks first. The day card says "Applies to every Tuesday" because the schedule repeats weekly.
- **Booking Calendar** (`booking_calendar_screen.dart`, `/designer/bookings/calendar`, from Bookings → View Calendar, and from My Profile → Booking Calendar at `/designer/profile/calendar`; one screen, `calendarPath` / `bookingPath` keep the pages it opens in the tab it was opened from): Month / Week / Day views (arrows step by that unit), green dot = bookings, grey dot = blocked, selected day's bookings (tap → booking details) and its blocked time with a remove button, "Upcoming This Week" chips. Opens on today if it has bookings, else on the next booked day. Cancelled bookings are not shown.
- **Add Unavailable Time** (`add_unavailable_screen.dart`, `/designer/bookings/calendar/unavailable?date=`): multi-date calendar (past days disabled, Clear Dates), Full Day or Custom Time, reason chips, note (200), then one block per date. Warns when confirmed bookings fall in the blocked time (blocking does not cancel them). Shared calendar / switch / stepper / time-range pieces: `presentation/widgets/schedule_widgets.dart`.
- Tests: `test/designer_availability_test.dart`.

### Services form, Portfolio, Notifications (DESIGNER) — Figma 125:811, 125:994, 108:4, 128:6
- **One source with the customer side.** Manage Services, the store page, the service popup and booking all read the signed-in designer's `MockBackend` services (`MockService.status`: active / inactive / draft; customers see only active). My Portfolio edits `MockDesigner.collections`, the very collections customers browse on the store's Portfolio page (rows are replaced, never mutated, because starting collections are shared between mock designers); customers do not see an empty category. Booking studio address = the store's address. `MockBackend.resetContent()` restores services and portfolio too.
- **Add / Edit Service** (`services/presentation/screens/service_form_screen.dart`; `/designer/service/new`, `/designer/service/:id`, full screen): title (100), category picker, description (500), price (digits), delivery picker, up to 5 images (`MediaPicker`, 5 MB max, first = cover, remove), Publish switch (off = draft). Validation shows after the first Save; leaving with changes asks first. Opened from Manage Services "Add New Service" and a card's Edit. `DesignerServiceRepository` gained `loadCategories`, `loadService`, `createService(ServiceDraft)`, `updateService`.
- **My Portfolio** (`portfolio/presentation/screens/my_portfolio_screen.dart`, the designer Portfolio tab): the designer's **categories**, with the same card as the store's Portfolio page (cover, name, "n Photos"), total image count, Add New / Add Category tile, tips. Tap = `PortfolioCategoryScreen` (`/designer/portfolio-category/:id`): upload more images (several at once), remove one, rename, delete. "…" on a card = add images, rename, delete. **Add to Portfolio** (`add_portfolio_screen.dart`, `/designer/portfolio-category/new`): only the category name and its images. **No limits** on categories or images (5 MB per image). `DesignerPortfolioRepository` (`Services.instance.designerPortfolio`): `loadCategories`, `loadCategory`, `createCategory`, `renameCategory`, `addImages`, `removeImage`, `deleteCategory`; a name can be used once (`DuplicateCategoryException`). Shared pieces in `portfolio/presentation/widgets/`.
- **Notifications** (`notifications/…/designer_notifications_screen.dart`, `/designer/home/notifications`): filter chips (All, Bookings, Messages, Reviews, Payments, Updates), groups Today / Yesterday / This Week / Earlier, unread dot, "Mark all as read". Tap marks read and opens the booking (`bookingId`), Bookings (weekly summary) or Portfolio; messages / reviews / payments are `TODO(confirm)`. `NotificationCenter` (`Services.instance.designerNotifications`, a ChangeNotifier) feeds both the page and the bell badge in `DesignerTopBar`, so the count is the same everywhere; the bell opens this page and the avatar opens My Profile. Mock notifications are built from the real mock bookings and portfolio.
- Tests: `test/designer_tools_test.dart`.

### Own store, posts and reels (DESIGNER) — Figma 496:628, 494:101, 494:211, 499:936, 499:1910, 503:441, 503:785
- **One store page for both roles.** `DesignerProfileScreen(viewer: StoreViewer.customer | owner)` is the page customers see; `MyStoreScreen` (`/designer/store`, `?tab=post|reels`) loads the signed-in designer's `DesignerAccount.storeId` and shows the same page with `StoreViewer.owner`. Owner differences only: no wishlist heart, **Edit Profile** instead of Follow, Posts / Followers counts, "…" menu on every post and reel tile (with likes and a pin mark on posts), footer **Create Post** (Post tab) / **Create Reel** (Reels tab) instead of Book Appointment, Services "View All" → their Services tab, service popup without Book Now, reel tap → their own player (`AppRoutes.myReels`). Never copy the page for the designer; add a role switch instead.
- **Action sheets** (`designer/content/presentation/widgets/content_actions.dart`, `manageContent(kind:, item:)`): Edit, View Insights, Pin to Profile (switch, saved at once, rolled back on failure), Save to Device, Share Reel (reels), Delete (confirm). Returns whether something changed so the caller reloads. Insights / Save / Share are `TODO(confirm)` snackbars.
- **Editors**: `PostEditorScreen` (Create `/designer/content/post/new`, Edit `/designer/content/post/:id`) and `ReelEditorScreen` (`/designer/content/reel/new`, `/designer/content/reel/:id`); `postId` / `reelId` null = create. Shared fields in `widgets/editor_widgets.dart` (top bar, caption with n/2200, hashtag chips, setting rows, product picker, discard / delete confirms). Post: photos (gallery via `MediaPicker`, max 10, tap a thumbnail to preview, "Set as / Change Cover", remove), caption (required), hashtags, Tag Products (store services), Tag Location, Audience, Delete in edit. Reel: video (required, `MediaPicker.pickVideo`), Cover tool, caption, hashtags, location, audience; Trim / Filters / Text / Music and video preview are `TODO(confirm)` (need a video SDK / `video_player`). Editors pop `EditorResult.saved | deleted`; leaving with changes asks first.
- **My Reels** (`MyReelsScreen`, `/designer/my-reels`): grid with play mark, length, title, date and "…" menu; Create / Create Reel buttons; tap plays the reel.
- **Data**: `ContentRepository` (`designer/content/domain/content_models.dart`; `Services.instance.content`): the signed-in designer's own posts/reels (server knows who, no id passed). `MockContentRepository` edits `MockBackend` in place (`addPost`, `replacePost`, `removePost`, pins…), so the customer store, feed, reel player and dashboard counts all change at once; picked photos are "uploaded" to `MemoryImages` (`memory://…`, shown by `AppImage`). The real API uploads files and returns URLs. Tests call `MockBackend.resetContent()`.
- Tests: `test/designer_content_test.dart`.

## 4. Shared widgets

| Widget | File | Notes |
|---|---|---|
| `AppLogo.large()` / `.compact()` / `.medium()` / `.inline()` | core/widgets/app_logo.dart | The Flaunze wordmark artwork everywhere (`AppImages.logoWordmark` = `assets/images/logo_flaunze.png`, transparent, 817 × 399: dark green lettering, gold needle and globe, deep red thread and pin). `.large()` (welcome screen, dark photo) uses the light version `logo_flaunze_light.png` (cream lettering) with the tagline in capitals. `.compact()` / `.medium()` are centred with the tagline. `.inline(subtitle: …)` is left-aligned with the subtitle under it (home: "Designer Marketplace", dashboard: "Designer Panel"). The app name `AppLogo.name` is "Flaunze". The code and package names (`DesignHubApp`, `design_hub`) were kept. |
| `NotificationBell` | core/widgets/notification_bell.dart | `outlined: false` removes the white circle; `dotColor` / `dotSize` / `dotBorderColor` style the unread dot; `showCount: true` shows a number badge instead ("9+" above 9). |
| `AppButton` | core/widgets/app_button.dart | `iconAsset` trailing, `gradient` for gold, `labelStyle`, `height`, `radius`. |
| `FitScroll` | core/widgets/fit_scroll.dart | Replaces plain scroll views. No scrolling on normal phones; scrolls only on very small screens / large text. |
| `AuthWaveFooter` | auth/widgets/auth_decorations.dart | Bottom wave + flower artwork. It grows with the screen width so the whole flower shows (`height` is only the minimum) and sits above the phone navigation bar. Put it first in the Stack so it stays behind the content. Negative `bottom` bleeds off-screen. |
| `LeafDecoration` | auth/widgets/auth_decorations.dart | Rotated leaf SVG placed by centre point in the 402 px design frame (`anchorRight` keeps it in the corner). |
| `LabeledField`, `StackedField`, `PasswordToggle`, `AppCheckbox`, `OrDivider`, `GoogleButton`, `AuthSwitchPrompt`, `AuthBackButton`, `StepLabel` | auth/widgets/auth_form_widgets.dart | Form building blocks used by login/signup/profile/role. |

## 6. User section (after login)

Log In (User tab) → `/home`. "Explore Designers" on the success screen also goes to `/home`.

### The one user navigation bar
- `UserBottomNav` (`features/user/shell/presentation/widgets/user_bottom_nav.dart`): floating capsule with Home · Feed · raised **Reels** button · Bookings · Profile. `UserTab` enum defines the order.
- `UserShell` (`.../screens/user_shell.dart`) puts the bar under every user page. It is the builder of a go_router `StatefulShellRoute.indexedStack` in `app_router.dart`; each tab is a branch (`/home`, `/feed`, `/reels`, `/bookings`, `/profile`). Switching tabs keeps each tab's scroll state.
- **To add a new user page:** create the screen, then either add a `GoRoute` inside the matching branch (sub-page keeps the bar) or replace the `ComingSoonScreen` of that tab. The branch order must match `UserTab`.
- **Reels is full screen:** on the Reels tab `UserShell` shows no bottom bar. Its Back button, and the Android back gesture (`BackButtonListener` in `ReelsScreen`, only while the tab is on screen), go to Home, where the bar returns.
- Pages scroll under the bar; use `MediaQuery.paddingOf(context).bottom` as bottom padding (the shell uses `extendBody: true`, see `UserHomeScreen`).
- Feed, Reels, Bookings and Profile are built (below).

### Home screen (Designer Marketplace) — `user/discovery/presentation/screens/user_home_screen.dart`
- Data: `UserHomeScreen` → `DiscoveryRepository.loadHomeFeed(city)` (interface in `domain/`) → `MockDiscoveryRepository` (`data/`, fake delay, `simulateError` / `simulateEmpty` flags). Renders loading skeleton, empty, error + Retry, and data via a `FutureBuilder`.
- Header: `_Header` with `AppLogo.inline(subtitle: 'Designer Marketplace')`, location picker (`📍 {city} ⌵`), notification bell with unread indicator, and user profile avatar with gold border.
- Search row: `_SearchAndFilterRow` with search box ("Find designers, styles, or stores...") and dark green filter button (`AppIcons.slidersHorizontal`).
- Feed sections (`_Sections`):
  1. `HeroCarouselBanner`: Auto-advancing luxury carousel (eyebrow, title, subtitle, gold pill button, pagination dots). **The slides are admin content**: `HomeFeed.heroSlides` (`HeroSlide`: eyebrow, title, subtitle, buttonLabel, imageUrl, `styleId`), in order; none hides the slider. The button opens that style's results (`styleId` matched against `feed.styleCategories`), else search. Colours stay the app's. Mock: 4 slides in `MockDiscoveryRepository`. Test: `test/home_slider_test.dart`.
  2. `ExploreByStyleRow`: "Explore by Style" (Playfair Display) + See all, with 7 round category photos (bundled in `assets/images/styles/`) (Bridal, Sarees, Lehengas, Blouses, Indo-Western, Gowns, Custom Design) displaying garment/dress-only photography (no human models). Categories are provided dynamically by the discovery API via `StyleCategory` models and editable by administrators in the backend admin panel (`MockBackend.updateStyleCategory`).
  3. `Designers Near You`: "Designers Near You" (Playfair Display) + See all, with horizontal `NearbyDesignerStoreCard` boutique cards (`Aarohi Couture`, `Label Nyra`, `Riwaaz Studio`) displaying storefront photo, `✓ Verified` badge, heart button, rating, reviews, distance, category tags, and a `View Store →` button in the app primary colours (green fill, white text). Every card fills the row height and the button is pinned to the bottom, so the buttons line up whatever the number of tag rows. Card height grows with text size (`textGrowth`).
  4. `EditorialBannersRow`: Editorial curated banners ("Wedding Edit" in emerald green and "Festive Finds" in champagne gold) side-by-side with circular arrow buttons and Indian fashion photos.
  5. `Top Designers`: "Top Designers" (Playfair Display, crown icon) + See all, with 5 circular `TopDesignerAvatar` items with gold verified badges (`Aarohi Couture`, `Label Nyra`, `Riwaaz Studio`, `Meher Designs`, `Kavya Designs`) and their real follower counts (`DesignerSummary.followerCount`).
  6. `ExploreCollectionsRow`: "Explore Collections" (Playfair Display, grid icon) + See all, with 3 cards (Bridal Lehengas, Designer Sarees, Custom Designs).
  7. `BecomeDesignerBanner`: "Become a Designer on Flaunze", with draped mannequin image and `Join as a Designer →` gold CTA.
  8. Stores: "Stores" (store icon) + See all, then a vertical list of `StoreListCard` cards (`HomeFeed.stores`, the best-rated stores in the city). Each card has a wide store photo on top with a heart (top right), and a green rating chip (bottom right), no logo; below it are the name (Montserrat 15 semibold, like the other home cards) with an ↗ arrow, the category in capitals (`category`), the area and a two-line pitch (`description`). Tapping a card opens that store.
- Row heights fit their content: Explore by Style is `80 + 16 × textGrowth` and Top Designers is `78 + 30 × textGrowth`, so there is no empty band under either row.
- Bell → Notifications, avatar → Profile, city → the location popup (below; a crosshair icon while on live location, a pin while browsing a city). The logo shrinks to fit narrow phones; hero, editorial and collection cards grow with large text; the hero button has a 48 px tap area. All colours are palette roles (no `Color(0x…)`).
- Retains compatibility with `UserBottomNav` in `UserShell` and sub-routes.

### Search screen — `user/discovery/presentation/screens/user_search_screen.dart`
- Opened by tapping the Home search bar: `context.push(AppRoutes.search)` → `/home/search`, a sub-route of the Home branch, so the bottom nav stays visible with Home active. Back pops to Home. (Replaced the old "Find Your Perfect Designer" page with popular-search chips and Featured Designers.)
- Layout: back + city (opens the location popup) + bell, search field (autofocus, clear button while there is text) + Filters button, the list of search terms, "Designers (N results)" + See all, then designer rows (photo, name, rating · reviews · distance, tags on one line, heart, `SponsoredBadge` when promoted).
- Data: `DiscoveryRepository.loadSearchSuggestions(query, city)` → `List<String>` (popular searches while the field is empty, shown under "Popular Searches") and `searchDesigners(query, city)` → `List<DesignerSummary>`. Both are asked again 300 ms after the last keystroke; only the answer to the latest request is shown. The page lists the first `UserSearchScreen.previewCount` (6) designers; **See all** (only when there are more) opens the results page with the same text.
- A search term fills the field, closes the list and searches; typing again reopens the list. States: loading skeleton, error + Retry, nothing found ("No designers found for …").
- **Filters** (`widgets/search_filter_sheet.dart`, `showSearchFilters`): bottom sheet with Distance (one of the listed km, tap again to clear), Fashion Category (any number), Service Budget (range slider; an end of the slider = no limit on that side) and "Has appointment availability". Cancel changes nothing, Apply Filters returns a `DesignerFilters`, Reset all clears the sheet. What the sheet offers comes from `DiscoveryRepository.loadFilterOptions()` (`SearchFilterOptions`: distances, `FilterCategory` id/label/iconKey, budget min/max/step/marks); the icon is picked by `filterCategoryIcon(iconKey)` with a fallback. The choices go to `searchDesigners(filters:)`, and `FilterButton` shows how many kinds of filter are on. See all passes `SearchRequest(query, filters)` to the results page, where the Filters button and the Category / Price chips open the same sheet. Mock: distance from `MockBackend.distanceKm`, category by words in the designer's tags / categories / service titles, budget = an active service priced in range, availability = `MockSchedule.accepting` (store open today when no schedule).
- `TODO(confirm)`: the heart is kept on the page only until a favourites repository exists.
- Tests: `test/user_search_test.dart`.

### Search results (Figma 173:788) — `user/discovery/presentation/screens/search_results_screen.dart`
- Route `/home/search/results` (query in `extra`). Header is the shared `DiscoveryHeader` (`widgets/discovery_header.dart`, also used by the search screen).
- Data: `DiscoveryRepository.searchDesigners(query, city, sort)` → `List<DesignerSummary>`; `DesignerSort { nearby, rating }`. Sorted by distance or rating. States: loading skeleton, error + Retry, empty text.
- Search field (clear button only while it has text; submit re-runs the search), filter button, chips (Nearby / Rating really sort; Category / Price / Filters open the Filters sheet; Map View is a `TODO(confirm)` snackbar), then `SearchResultCard` rows. A card opens the designer profile; the heart toggles locally; `SponsoredBadge` shows when `isPromoted`.

### Designer profile — `features/user/designer_profile/`
- Route `/home/designer/:id` (`AppRoutes.designerProfile(id)`), a sub-route of the Home branch placed on the root navigator (`parentNavigatorKey`), so it opens full screen without the bottom nav; Back returns to the tab it came from. The Reels tab's "View Store" (`/reels/designer/:id`) works the same way. One screen, `DesignerProfileScreen`, with three tabs (`DesignerTab { store, post, reels }`).
- Data: `DesignerRepository.loadProfile(id)` → `DesignerProfile` (services, portfolio, reels, opening hours, address…). The mock builds it from that designer's own `MockBackend` row, so every designer has their own store; an unknown id throws `DesignerNotFoundException` and the page shows "This designer is no longer available." States: loading skeleton, error + Retry, not found.
- **Layout (all tabs):** a full-width `StoreBanner` (188 px + status bar) that runs under the status bar (light status icons), with the store name in capitals and `DesignerProfile.tagline` on a dark fade at its left (the name shrinks to one line so it never reaches Back), with `StoreTopButtons` floating over it: white circle Back · Share · "…" (the owner gets no "…"). Once the banner scrolls away the buttons sit on a solid page-coloured bar and the status icons turn dark. Then `ProfileHeader`: 80 px logo in a white ring, pulled up 44 px to overlap the banner's foot, name + verified badge, `@handle` (`DesignerProfile.handle`, from the backend), bio, Posts / Followers counts with Follow (customer) or Edit Profile (owner) under them (when the column is under 240 px wide they drop below the bio), and area · distance. Then `ProfileTabs`: three 48 px pills with icons; the current one is filled green, the others white with a border.
- **Store tab:** `StoreTab`, top to bottom:
  - Fonts: Playfair Display only for main headings (store name, section titles, page and popup titles); Montserrat for everything else, including names on cards (owner name, service titles), numbers, buttons and tabs.
  - Section titles use the Home style: Playfair Display 18 bold in `AppColors.primary`, with a gold Montserrat "View All →" (`AppColors.secondary`).
  - **Store Information**: one white card with hours · address · distance + drive time (the three stack when the card is narrow).
  - **About the Designer** (`DesignerProfile.owner`, a `StoreOwner`): photo, name, role ("Founder & Designer"), about text (4 lines), Experience (`8+ years`) and Languages. "View Full Profile →" opens `showDesignerAbout`, a bottom sheet with the whole text, specializations and skills. The designer edits this on About Me / Skills (`DesignerProfileRepository.saveExpertise`), and the mock writes it to `MockBackend.owners`, so the store shows it at once.
  - **Our Services**: scrolling 120 px cards (photo, title, price, days) with "View All →".
  - **Portfolio Highlights**: scrolling portrait tiles (38 % of the screen width, 130–180 px, 1.3× tall), so about 2½ show and the cut-off one hints at scrolling. Each tile has the collection name on a dark fade and a ripple on tap, and opens that collection. "View All →" opens the Portfolio page.
  - **Connect with Designer** (`DesignerProfile.socialLinks`, `StoreSocialLink` + `SocialNetworkKind`): exactly the links the designer saved on Edit Profile, in the form's order: Social Links (YouTube, Facebook, Pinterest, Other) then the Website field. Empty fields show no button; there is no network the form does not have (no Instagram). Equal-width outlined buttons, three to a row (two when there are four); Other shows the globe and Website the link icon, as on the form. A tap opens the link through `Services.links` (`LinkLauncher`, `core/utils/link_launcher.dart`); if no app can open it, a "Could not open …" message shows. Mock: Edit Profile saves to `MockBackend.socialLinks` and the store reads it. On the owner's own store (no footer) the page keeps this row above the phone's navigation bar.
  - Footer: Get Directions + Book Appointment. The footer always spans the screen. With booking off, Get Directions is alone and becomes the main button: filled green, full width, 56 px, with the distance and drive time under it ("3.2 km · ~ 12 min drive", `ProfileFooter.distanceLabel`) and "Open Maps →" on the right (test: `test/profile_footer_test.dart`).
  - The model still carries `categories`, `promoUrl`, `featuredCollections` and `rating`, but the page does not show them.
- **Post tab** (Instagram style): a 3-column grid of that designer's feed posts (`FeedRepository.loadDesignerPosts(id)`, `GET /designers/{id}/posts`; `widgets/posts_tab.dart`), first photo per tile, a layers mark when a post has several photos. States: loading, error + Retry, "No posts yet." Tapping a tile opens `DesignerPostsScreen` (`/store/:id/posts?start=postId`, `AppRoutes.designerPosts`): the same posts as a feed with the Feed's `FeedPostCard`, opened scrolled to the tapped post; like/save use the feed repository, so they match the Feed; **double-tap a photo to like** (`FeedPostCard`, on the Feed too): a big white heart pops over the photo (`_LikeBurst`, `AppAnimations.likeBurst`; it only fades with reduced motion), a light vibration, and the post is liked through the same optimistic `onLike`. A double tap never unlikes; on a liked post it just replays the heart. The small heart bumps when a like lands (`AppAnimations.likeBump`), not for posts already liked on load. Swiping between photos still works; the author row / Back return to the store. Mock: each designer also gets older generated posts (`MockBackend._archive`) so the grid is full.
- **Reels tab** (Figma 182:2225): every reel in one 3-column grid (no tag filter chips). Footer: one wide Book Appointment button. A reel opens the player, whose top bar shows only the "Reels" title (no Posts tab) in every player: Reels tab, store reels and My Reels.
- Category icons (`AppIcons.category*`, used by service icons, search filters and booking confirmed) are Figma SVGs in `assets/icons/categories/` (dress, hanger, crown, diamond) because Lucide has no equivalent; the verified badge is `assets/icons/verified.svg` (two colours, so it is drawn with `SvgPicture`, not `AppIcon`). The logo falls back to a gold monogram built from the name when `logoUrl` is null.
- **Follow** goes through the app-wide `FollowStore` (optimistic, rolled back with a snackbar if the server refuses), so it is remembered and the Feed's "Designers You Follow" updates at once. The wishlist ("…" → Save to wishlist) is still local (`TODO(confirm)`: favourites repository). Share, Get Directions and the other View All links are `TODO(confirm)` snackbars; Services "View All" opens Our Services and a service card opens its popup. `?tab=reels` / `?tab=post` open that tab. A reel tile opens the store reel player (only this designer's reels, starting at the tapped one); its Posts tab comes back here on the Post tab.
- New formatters: `distanceShort`, `ratingWithReviews`, `driveTime`, `days`, `hoursRange`.

### Reel player (USER + DESIGNER, shared) — `features/reels/`
- One screen, `ReelsScreen(scope:, startReelId:)`: vertical full-screen pages (poster/video, like + count, designer avatar/name/verified/@handle, caption + hashtags, "Original Audio" pill, View Store), top bar Back · Reels/Posts · more (…). Widgets in `presentation/widgets/reel_view.dart`.
- **Only the scope differs** (`ReelScope` in `domain/reel.dart`, one backend endpoint each):

| Scope | Opened from | Shows | Differences |
|---|---|---|---|
| `AllReels` | User Reels tab `/reels` (`?start=` from a home card) | every designer's reels | View Store → `/reels/designer/:id` (stays in the tab); Posts → Feed; more → View store / Report |
| `DesignerReels(id)` | A store's Reels tab → `/store/:id/reels?start=` | that designer only | View Store / Back → back to the store; Posts → store's Post tab |
| `MyReels` | Designer dashboard Reels tile → `/designer/reels` | the signed-in designer's own reels (server decides from the session) | no View Store, like count read-only, more → Delete reel (with confirm) |

- Data: `ReelRepository.loadReels(scope, startReelId:, cursor:)` → `ReelPage(reels, nextCursor)`; the next page loads 2 reels before the end. `setLiked` (optimistic, rolled back with a snackbar), `report`, `delete`. App-wide instance: `Services.instance.reels`. Mock: `MockReelRepository` built from `MockBackend` (`mediaUrl`, `caption`, `hashtags`, `likes` on `MockReel`; `MockBackend.signedInDesignerId` = the designer-side store).
- **Videos play.** `ReelVideo` (`presentation/widgets/reel_video.dart`, `video_player`) shows `posterUrl` and plays `videoUrl` over it once loaded: looping, only the reel on screen (`ReelView.active`), paused when its tab is hidden or a page covers it (`TickerMode`) and when the app goes to the background; tap pauses / resumes; `ReelMuteButton` (above the like button, only when the reel has a video) mutes every reel for the session (`ReelVideo.muted`). A missing or failing video keeps the poster. `ReelVideo.enabled` is off by default so tests never reach the plugin; `main()` turns it on. Mock reels use real Pexels videos (540×960 MP4 from `videos.pexels.com`, Pexels License) with each video's own first frame as the poster and grid tile (`MockMedia.video…` / `poster…`, `MockReel.videoUrl`). A designer's edited reel keeps its video; a newly picked file has no URL in the mock (`TODO(backend)`: upload and return the CDN URL).
- Designer side has no store page yet, so its entry point is the dashboard Reels tile; a future designer store Reels section should push `AppRoutes.myReels(startReelId:)`.
- Tests: `test/reels_test.dart` (scopes, start reel, paging, like, own-only delete, store → only that designer, designer view).

### Our Services + service popup (USER) — Figma 267:1792 / 267:2007
- `designer_profile/presentation/screens/services_screen.dart`, route `<store path>/services` (`AppRoutes.storeServiceList(path)`), a child of the store route in both the Home and Reels tabs; full screen like the store, and Back returns to the store. Opened from the store's Our Services "View All".
- Layout: Back link, hero card ("OUR SERVICES / Crafted for Every Occasion"; picture = `BannerSlot.servicesHero`, backend may replace it), search field (filters title + description on the device), "Our Services" + count, `ServiceListCard`s (photo, icon badge, title, description, price | days, chevron). States: loading, error + Retry, designer removed, no services, no search match.
- Data: `DesignerRepository.loadServices(designerId)` (`GET /designers/{id}/services`) → `DesignerService` (now also `description`, `about`, `iconKey`, `photoUrls`; `gallery` falls back to the cover). Icons come from the backend `iconKey` via `serviceIcon()` with a fallback for unknown keys. Mock: `MockBackend.serviceDetails` fills text/icon/photos from a template per kind (blouse, festive, menswear, fabric, saree, gown, bridal); Aarna Couture has the six services from the design (`assets/mock/services/`).
- Popup (`widgets/service_detail_dialog.dart`, `showServiceDetail`): photo gallery (240 px tall; swipe, prev/next, counter, thumbnails; tap a photo → full screen), icon + title + description, Starting from / Delivery Time, About this Service, Book Now. Also opened from a service card on the store page. Book Now → `AppRoutes.bookAppointment(id, serviceId:)`, and `BookAppointmentScreen.initialServiceId` pre-selects it.
- **Full-screen photos** (`core/widgets/photo_viewer.dart`, `showPhotoViewer(context, photos:, initialIndex:, title:)`): dark page on the root navigator; swipe between photos, pinch or double-tap to zoom (paging stops while zoomed), prev/next arrows, title + "2 / 5" counter, "x" to close. Opened by tapping a photo in the collection popup and in the portfolio collection gallery (`collection_gallery_screen.dart`). Test: `test/photo_viewer_test.dart`.
- Store page "Our Collections" cards (`store_tab.dart` `_ServiceCard`): 44% of the screen width (160–210 px), photo 0.9× the width, title 13.5 / price 16 / delivery 12 px, so about 2¼ cards show and the row scrolls.
- Tests: `test/services_test.dart`.

### Bookings tab (Figma 55:625) — `features/user/bookings/`
- `domain/booking.dart`: `Booking` + `BookingStatus` (requested, confirmed, completed; `isUpcoming`).
- `BookingRepository` (interface) → `MockBookingRepository` (fake delay, `simulateError`/`simulateEmpty`).
- `BookingsScreen`: header + bell with dot, filter pills (All / Upcoming / Completed, working), promo banner (Explore Designers → `/home`), then sections. States: loading skeleton, error + Retry, per-section empty text.
- The user side has no cancel or reschedule: no buttons, no Cancelled filter or status. An upcoming card has only View Details (a full-width button under the card details; finished cards get a full-width Book Again). View Details / Book Again are `// TODO(confirm)` placeholders (Book Again goes to Home).
- `BookingCard` (`presentation/widgets/booking_card.dart`) is reusable for the future designer-side list.

### Profile tab (Figma 55:853) — `features/user/profile/presentation/screens/profile_screen.dart`
- Header (photo + dark green overlay, avatar with camera badge, name, Edit profile, city), Complete-profile banner, Wishlist / Coins tiles (the old rupee Wallet tile was removed), menu rows (`_MenuRow`).
- **Notifications (customer)** (`features/user/notifications/`, `/notifications`, full screen over the bottom bar; bookings, store and coins targets use `go` because they live in tabs, and posts / reels use `push`): `UserNotificationRepository` (`loadNotifications` newest first, `markRead`, `markAllRead`) behind the app-wide `UserNotificationCenter` (`Services.instance.userNotifications`, optimistic). The screen has filter chips (All / Bookings / Designers / Rewards, `UserNotificationFilter`), Today / Yesterday / This Week / Earlier groups, unread rows tinted with a red dot, "Mark all as read" and a ⚙ shortcut to notification settings. A tap marks the row read and opens it: booking → booking details, review request → that store, new post / reel → that post / reel, coins → Coins page. Every customer bell (Home, Feed, Search, Bookings, discovery header) is `UserNotificationBell`: live unread dot, opens the page. The mock builds rows from the real mock data: next appointment reminder, booking confirmations, review requests for completed visits, followed designers' newest posts and a reel, coins and a welcome note; rows older than 3 days count as read. This replaced the fixed `Session.unreadNotifications`.
- **All Styles** (`discovery/presentation/screens/all_styles_screen.dart`, `/styles`, full screen): Home → Explore by Style → **See all** (it used to open Search). It calls `DiscoveryRepository.loadStyleCategories(city)`, where each `StyleCategory` has an optional `designerCount`, and shows a two-column grid of tall photo tiles: name and "N designers" (or "Coming soon") on a dark fade, with a ripple. A tile opens the search results for that style's tag. The mock counts nearby designers whose tags, categories or services mention the style.
- **Service price ranges (both sides):** every service has `price` (lowest, the range starts here) and `priceMax` (highest; `null` or equal = one fixed price), on the designer `DesignerService` / `ServiceDraft`, the customer `DesignerService`, `MockService`, the store-setup `ServiceDraft` (`priceInr` / `priceMaxInr`) and `Booking` (quoted range). Shown with `Formatters.priceRange(min, max)` → "₹15,000 – ₹25,000", or "₹15,000" for a fixed price. Narrow cards (store page service strip, store-setup preview) use `compact: true` → "₹15K – ₹25K". Designer forms (Add / Edit Service, store setup step 2) have **Price From** and **Price Up To**: both required, From ≥ `minServicePrice`, Up To ≥ From; the error shows while typing once the number is full length. The search budget filter matches a service whose range overlaps the budget. Mock rows without a top price get about +60 % (rounded to ₹500) in `MockBackend.serviceDetails`.
- **Wishlist** (`features/user/wishlist/`): `WishlistRepository` (`loadSavedIds`, `loadWishlist` → `DesignerSummary` cards, newest first, `setSaved`) behind the app-wide `WishlistStore` (`Services.instance.wishlist`, optimistic like `FollowStore`, rolled back with "Could not update your wishlist." if the server refuses). Every heart uses `toggleWishlist(context, id)`: Home "Designers Near You" and "Stores" cards, search tiles, search results, and the store page "…" menu (that one confirms with a snackbar). The Wishlist tile shows the live count and opens `/profile/wishlist` (`WishlistScreen`: `StoreListCard`s; un-hearting removes the card; empty state → Explore designers). The mock keeps hearts in memory; a new sign-in starts empty (sign-out rebuilds `Services`).
- **Coins wallet & coupons** (`features/user/rewards/`):
  - **Earning:** liking a reel (`reels_screen.dart` `_toggleLike`) or a feed post (Feed and a designer's Posts page, `FeedPostCard.onLike`, so double-tap too) calls `LikeRewards.onLiked(designerId, contentId, isReel)` after the like is saved. `WalletRepository.earnForLike` adds **1 coin from that designer, once per post / reel**: like, unlike and like again earn nothing more (the server enforces this). Failures never undo the like.
  - **Popup once per app run:** the first coin earned after the app starts shows `showCoinEarned` ("+1 Coin Earned!", spinning gold coin, sparkles, View Wallet). `LikeRewards._celebratedThisRun` is memory only, so later likes just show the normal like animation and coins keep saving, while a full app restart shows it once more. With reduced motion the coin does not spin.
  - **Screens** (Profile branch, `wallet_screens.dart`):
    - `/profile/coins` My Wallet: total card → My Coupons, tabs By Designer / Recent Activity.
    - `/profile/coins/designer/:id` designer wallet: banner, "Your coins from X", tabs Available Coupons (cost + Unlock, or "Need N") / Activity, and Visit store.
    - `/profile/coins/coupon/:id` Coupon Details: discount, minimum order, validity, applicable on, and a bottom bar with the cost and Unlock Coupon. Once unlocked it shows the code with Copy.
    - `/profile/coins/my-coupons` My Coupons: Active (n) / Used (n), code + Copy + validity. Customers show the code at the store.
  - Coins are **per designer**: a coupon can only be unlocked with that designer's coins (`CouponException` "You need N more coins from X"). The Profile tile shows the total (`UserProfile.coinBalance`). The coupons a customer can unlock are the ones **the designer created** (Store Coupons, below): only live ones (switched on, not expired) and not already unlocked. An unlocked coupon keeps the terms it was unlocked with, even if the designer edits or deletes the offer later. The mock (`MockWalletRepository`, static state, `reset()` on sign-out and in tests) starts with coins at 4 designers and one active and one used coupon; it reads the offers from `core/mock/mock_coupon_offers.dart`. Codes look like `AARNA10`. Shared bits are `CoinBadge`, `CoinAmount`, `couponTierColors` and `UnderlineTabs`.
- **Store assistant number:** Edit Profile has an optional **Assistant Number** (`DesignerProfile.assistantPhone`, 10–13 digits, must differ from the designer's own phone). My Profile shows it as "Assistant: …". Customers see it as a `AssistanceCard` (`core/widgets/assistance_card.dart`: Store Assistance + number + Call, via `Services.instance.contacts`) on the store page right after Store Information, and on Booking Details right after the booking details card. Hidden when not set. Mock: `MockBackend.assistantPhones` (set for aarna-couture, anita-dongre, style-by-neha). Test: `test/assistant_phone_test.dart`.
- **Professions:** the designer profession pick list (`MockDesignerCatalogRepository.loadProfessions`) has only **Fashion Designer**.
- **Store Coupons (designer)** (`features/designer/coupons/`, `designer_coupon_screens.dart`, Home branch): designers set their own coin coupons, e.g. "20% off on orders over ₹11,999 for 100 coins".
  - `/designer/home/coupons` `DesignerCouponsScreen`: Live / Unlocked / Redeemed totals, then a card per coupon (percent badge, status Active / Paused / Expired, minimum order, coin cost, valid till, code, unlocked · redeemed counts). The switch pauses or resumes the coupon for customers; Edit and Delete (with a confirm) are on each card; Create Coupon is pinned at the bottom. Opened from Home → See All (All Actions) → Store Coupons.
  - `/designer/home/coupons/new` and `/designer/home/coupons/:id` `CouponFormScreen`: Discount % (1–90), Minimum Order ₹ (empty = no minimum), Coins Needed (1–10,000), Valid Until (date picker, tomorrow up to 1 year), Applies To (optional), Live for customers switch, and a live **customer preview** card at the top. Errors show after the first Save tap; leaving with changes asks to discard. Pops with the saved coupon and the list shows "Coupon created" / "Coupon saved".
  - `DesignerCouponRepository` (`Services.instance.designerCoupons`): `loadCoupons`, `loadCoupon`, `createCoupon(CouponDraft)`, `updateCoupon`, `setActive`, `deleteCoupon`. `MockDesignerCouponRepository` checks the same limits as the form (constants in `designer_coupon.dart`) and edits `MockCouponOffers`, the shared store the customer wallet reads, so a coupon a designer creates appears in the customer's wallet straight away. Each designer starts with 10 % / ₹2,999 / 50 coins, 15 % / ₹4,999 / 80 and 20 % / ₹7,999 / 120 (ids `<designerId>-c10/c15/c20`). Codes are the store's first word plus the percent, with a letter added if that code is already taken (`AARNA20B`).
  - Tests: `test/designer_coupons_test.dart` (create → customer unlocks, paused / deleted cannot be unlocked, server limits, the form flow).
- Name/city come from `MockSession`. Logout → `showConfirmDialog` → `/login`. Other rows are `// TODO(confirm)` snackbars.
- Shared dialog: `core/widgets/confirm_dialog.dart` → `showConfirmDialog(...)` returns `true` on confirm (PRD `ConfirmDialog`).

### User account pages (USER) — Figma 788:21195, 788:21688, 788:22080, 788:22455, 788:22875 — `features/user/account/`
- Opened from the Profile tab (child routes of `/profile`, so the bottom nav stays): **Edit profile** / Complete Profile / camera → `/profile/edit`; **My Location** → `/profile/location`; **Help & Support** → `/profile/help`; **Notifications** → `/profile/notifications`; **Account Settings** → `/profile/account` (+ `/password`). My Gift Cards is still `TODO(confirm)`.
- One repository: `UserAccountRepository` (`domain/user_account.dart`, `Services.instance.userAccount`) with details, location, notification preferences, help content, feedback, change password, delete account. `MockUserAccountRepository` keeps the extra fields per signed-in user; name, email, city and photo live in `Session` (so Home's greeting and city follow an edit). The Profile tab's `MockProfileRepository` reads the same details and counts `profileCompletion` from the filled fields.
- **Edit Profile**: name, email, phone (text), date of birth (date picker), gender and city (`showOptionPicker`), photo via `MediaPicker`; errors after the first Save; leaving with changes asks first; pops `true` so the Profile header reloads.
- **Location Preferences**: current location card (Location On/Off pill, Use Current Location; the detected city becomes `Session.city`, which Home uses for nearby designers) and the "Browsing <city> · Change" row. **No saved addresses**: they were removed, because the customer's location (live or chosen city) is what is kept for records and analytics, and nothing is delivered. The position is real: the repository calls `DeviceLocation` (`lib/core/location/device_location.dart`), which asks for permission and reads GPS with `geolocator`, then names the place with `geocoding` (Android + iOS; permissions are declared in `AndroidManifest.xml` and `Info.plist`). `DeviceLocation.instance` is `FakeDeviceLocation` by default and `main()` installs `GeolocatorDeviceLocation`, so tests never touch the plugin. Failures arrive as `LocationException` → `AccountException` → toast. The mock maps OS city names to the app's ("Bengaluru" → "Bangalore"); `TODO(backend)`: send `DevicePlace.latitude/longitude` and let the server pick the city and nearby designers.
- **Location everywhere**: no screen has a fixed place. `Session` holds the customer's `city`, `country` and last position (`latitude`/`longitude`) and fires `Session.changes` when any of them changes; Home, the search pages and the Profile header listen and reload. Home calls `userAccount.syncLocation()` when it opens (a quiet GPS refresh, only when location is on, never opens settings). The city label on Home and on the search header opens the location popup. In the mock, each designer has studio coordinates and `MockBackend.distanceKm` / `driveMinutes` / `nearby()` measure from the phone, or from the centre of the chosen city when location is off (`nearbyRadiusKm` = 50); Home shows "No designers near <city> yet." when nothing is in range. `TODO(backend)`: send the position with discovery requests and return `distanceKm` from the server.
- **Notification Settings**: master switch + seven `NotificationSetting`s in three groups; each change saves at once and rolls back on failure; with the master off the rest are dimmed but keep their values.
- **Help & Support**: admin-managed FAQs (search over question + answer, first 6 with View All, answer opens in a sheet, icon by backend key via `helpFaqIcon` with a fallback), Email / Call through `ContactLauncher` (copies when no app handles it), Chat `TODO(confirm)`, feedback sheet → `sendFeedback`.
- **Location popup** (`discovery/presentation/widgets/location_picker_sheet.dart`, `showLocationPicker(context)`), like the food-delivery apps but with **no address**, because nothing is delivered: the app only finds designers and stores near the customer.
  - Title "Choose your location" ("Where should we look?" the first time) and a "Search for a city" field.
  - **Use my current location**: live GPS through `userAccount.useCurrentLocation()`. It shows a LIVE badge and the detected area while on; errors (denied, GPS off) show inside the popup.
  - **Popular cities** come from `userAccount.loadCities()` as chips, with the current city ticked. While typing, matches show as rows, plus "Explore designers in “…”", so any city can be browsed (the name is title-cased).
  - A city goes through `userAccount.browseCity(city)`, which turns live location off, clears the position, sets `Session.city` (distances then come from the city centre) and saves it as `CurrentLocation(enabled: false, city:)`.
  - The popup closes with a snackbar ("Showing designers in Pune" / "…near you in Mumbai"). Home and search reload through `Session.changes`. A lock note says the location is only used to find designers.
  - **First open:** Home calls `LocationPrompt.maybeShow` after its first frame. It shows the popup once per run when `CurrentLocation.isSet` is false (new account: neither live location nor a chosen city). `test/flutter_test_config.dart` sets `LocationPrompt.auto = false`.
  - Location Preferences (Profile → My Location) has the live-location card and a "Browsing <city> · Change" row that opens the same popup. There are no saved addresses.
  - Tests: `test/location_picker_test.dart` and the Home city test in `test/user_account_test.dart`.
- **Account Settings**: Change Password (own page, checks the current password), Delete Account (sheet with password, then `Session.signOut()` and back to Welcome), App Permissions → Location Preferences; Two-step Verification, Login Activity and Data & Privacy are `TODO(confirm)`.
- Shared widgets: `presentation/widgets/account_widgets.dart` (`AccountPage`, `AccountCard`, `AccountRow`, `AccountSwitch`, `InfoNote`, `AccountButton`). Decorative art from the designs is in `assets/images/account/` (`AppImages`). Text is slightly larger than the Figma values (which go down to 8.6 px) so it stays readable.
- Tests: `test/user_account_test.dart`.

## 7. Screens that replaced the "Soon" placeholders

Every "Soon" tag and "coming soon" message is gone. Shared frame for these pages: `SimplePage` (+ `PageCard`, `PageSection`, `InfoRow`, `StatTile`, `StatGrid`, `AsyncView`, `PageButton`, `showPageToast`) in `core/widgets/simple_page.dart`. All data goes through repositories in `Services` (mock now).

**Google Maps / location**
- `MapsLauncher` (`core/utils/maps_launcher.dart`, real = `GoogleMapsLauncher`, `Services.instance.maps`): `directions(MapPlace)`, `show(MapPlace)`, `search(query)` open Google Maps URLs (app if installed, else browser). `MapPlace` uses the pin (lat,lng) when known, else name + address.
- Get Directions: store page footer, Book Appointment, Appointment Confirmed, user Booking Details → `maps.directions(profile.place / booking.place)`.
- **Store Location (designer)** `/designer/profile/location` (My Profile → Store Location): address line, landmark, area, city, pincode, "Use my current location" (GPS via `DeviceLocation` → pin + area/city/pincode), "View in Google Maps", Save, discard prompt. `StoreLocationRepository` (`features/designer/store_location/`); the mock writes `MockBackend.updateDesigner(address, area, city, latitude, longitude)`, so the customer store page, distances and directions use it at once.
- Search results → **Map View** `/home/search/results/map` (`DesignerMapScreen`): results nearest first, Directions per designer, "Open this area in Google Maps".

**User**
- Booking Details `/bookings/:id` (`UserBookingDetailsScreen`, `BookingRepository.loadBooking`): status, service, price, date/time, address, note, Get Directions, View store / Book again (no Call / Email buttons; the booking still carries the designer phone and email).
- **See all** on the Bookings tab: each section shows its first 2 cards; "See all →" (a 48 px button) opens `/bookings/upcoming` or `/bookings/past` (`BookingListScreen(kind:)`, upcoming soonest first, past newest first). Every card comes from `bookingCardFor`: upcoming → View Details; past → **Book Again** with that designer (`AppRoutes.bookAppointment(designerId)`), Home if unknown.
- Following `/feed/following` (Feed → See All): followed designers, Follow/Following.
- Post "…" (`showPostOptions`): Share (share sheet), View store, Report (`FeedRepository.reportPost`).
- Login Activity `/profile/account/activity`, Data & Privacy `/profile/account/privacy` (privacy toggles, request data copy, legal pages).
- Portfolio search (top-bar Search filters collections).
- Terms & Conditions / Privacy Policy `/legal/terms|privacy` (`LegalRepository`, public route).

**Designer**
- Analytics `/designer/home/analytics` (Dashboard → View Analytics; also Store Live "Grow"), Post/Reel Insights `/designer/home/insights/:kind/:id` (`DesignerInsightsRepository`).
- Reviews `/designer/home/reviews` (from a review notification; `DesignerReviewsRepository`).
- Client Profile `/designer/bookings/client/:name` and Booking Notes sheet (`editBookingNotes`) from Booking Details (`DesignerBookingRepository.loadClient / loadNotes / saveNotes`).
- About Me `/designer/profile/about`, Skills & Specializations `/designer/profile/skills` (`DesignerProfileRepository.loadExpertise / saveExpertise / loadSkillOptions`).
- Deactivate Account `/designer/profile/delete/deactivate`; Download Your Data (`AccountSettingsRepository.deactivateAccount / requestDataExport`).
- Content "…": View Insights, Save to device (share sheet "Save image"), Share (`ShareLauncher`, `core/utils/share_launcher.dart`, share_plus).
- Manage Services "View" = the customer service popup; Store Live buttons open the store, bookings, analytics, edit profile; verification "Contact support" opens the mail app; reel editor play button previews the video (`showVideoPreview`).

**Removed on purpose (initial release):** chat / messages, payments, gift cards / wallet, two-step verification, Google sign-in (no "Continue with Google" button). Reel editor Trim / Filters / Text / Music still need a video SDK and say so.

## Data architecture (mock now, backend later)

```
Screen ──asks──▶ Repository interface (domain/)
                     ▲                 ▲
           Mock…Repository        Api…Repository   (data/)
                     │
                MockBackend  (lib/core/mock/mock_backend.dart)
```

- **One switch.** `lib/app/di/services.dart` (`Services`) is the composition root. `Services.instance` is `Services.mock()` by default and `Services.api()` when built with `--dart-define=USE_MOCK_DATA=false --dart-define=API_BASE_URL=https://…` (`ApiConfig.useMockData` / `baseUrl`). To connect an endpoint: write `Api…Repository implements …Repository`, put it in `Services.api()`. No screen changes. Until a repository has an API version, `Services.api()` keeps the mock and prints a debug warning.
- **Screens never create mocks.** Each user screen takes an optional repository (`final FeedRepository? repository;`) and uses `widget.repository ?? Services.instance.feed`. Tests pass their own; the app uses `Services`.
- **Sample dates are relative to today.** The user's bookings (`MockBookingRepository`) and the designer's bookings (`MockDesignerBookingRepository`, also used by the dashboard, notifications and the calendar) are dated around the day the app is opened, so "Upcoming" is always ahead. Tests that expect fixed dates pin `MockDesignerBookingRepository.clock` before the first booking is read. The user Profile "Bookings" tile counts the same bookings as the Bookings tab.
- **Unknown address:** `NotFoundScreen` (`core/widgets/not_found_screen.dart`) is the router's `errorBuilder`; its button goes to the signed-in side's home.
- **Success tick** (Appointment Confirmed page): the page opens with a full-screen animation (`_ConfirmIntro`, built on the reusable `SuccessTick` in `core/widgets/success_tick.dart`). A green circle pops in, the white tick draws itself, a ring pulses and gold dots burst, then "Appointment confirmed" slides up. It vibrates as the tick completes, then fades (`AppAnimations.successTick` 1.5 s + `successFade` 0.3 s) to reveal the page. Tap to skip; skipped with reduced motion; `playIntro: false` opens straight on the page.
- **Add to Calendar** (Appointment Confirmed page): `CalendarLauncher` (`core/utils/calendar_launcher.dart`, real one = `DeviceCalendarLauncher` on the `add_2_calendar` package) opens the phone's calendar with a new event filled in from the `BookingRequest` (service + store name, date and slot, store address, the customer's note); the customer saves it there. Screens take the launcher as a parameter so tests pass a fake. Needs the `INSERT` event query in `AndroidManifest.xml` and the calendar usage texts in `Info.plist` (both added). The "confirmed via … Email" note on the Book Appointment form was removed, and so was the "A confirmation has been sent to your email and WhatsApp" box on Appointment Confirmed.
- **Every screen gets its data from `Services`.** No screen names a `Mock…Repository`: the constructor takes an optional repository (`null` = `Services.instance.<name>`), and `lib/app/di/services.dart` is the only file that decides mock or API. This covers all user and designer screens, password recovery and the banner pictures loaded in `main.dart`. Tests still pass a repository straight to a screen, or replace `Services.instance` (`test/services_switch_test.dart`).
- **Mock or API, and mock scenarios.** `--dart-define=USE_MOCK=false` (same switch as `USE_MOCK_DATA=false`) builds against the API; mock is the default. `--dart-define=MOCK_SCENARIO=slow|empty|error` (`core/mock/mock_scenario.dart`) runs the mock data in that state: `slow` makes every mock call take 3 s (`fakeDelay`), `empty` returns empty lists, `error` makes data calls fail. `Services.mock(scenario:)` applies it; login, sign-up, pick lists and the signed-in account keep working so the screens can be reached. Tests: `test/mock_scenario_test.dart`.
- **App-wide tests.** `test/screen_sweep_test.dart` opens every page (sign-in, user, designer) at 320×568, 402×874 and 800×1280, and again with empty and error mock data; a page fails on any overflow or exception, while loading or loaded. Add a new route to its lists. `test/forms_and_navigation_test.dart` covers login / sign-up validation, both bottom bars, logout and the login redirect. `integration_test/app_test.dart` runs the main user flow on a device (`flutter test integration_test/app_test.dart`); the flow itself is in `integration_test/main_flow.dart` and also runs without a device from `test/main_flow_host_test.dart`.
- **Hide-on-scroll bars.** Both shells wrap their body in `HideOnScroll` and their bottom bar in `HideOnScrollBar` (`core/widgets/hide_on_scroll.dart`), sharing one `ChromeVisibility` per shell. Scrolling a page down more than `AppAnimations.hideAfterScroll` hides the bar; a scroll up of `showAfterScroll`, reaching the top, a tab switch or any navigation (the shell gets the current `location`) shows it. Horizontal scrolls and overscroll are ignored; the Reels tab has no bar at all. A page's fixed header folds away with it when wrapped in `HideOnScrollHeader` (user Feed and the five designer tab pages' `DesignerTopBar`). Durations, curves and thresholds live in `app/theme/app_animations.dart`; `AppAnimations.of(context, d)` returns zero when the device asks for reduced motion. Tests: `test/hide_on_scroll_test.dart`.
- **UI rules from the UI audit (`UI_AUDIT.md`).** Use these instead of one-off versions:
  - Text colours: gold text and links use `AppColors.secondary` (5:1 on the page); `secondaryFill` is for fills, stars and dividers only. Grey text uses `textSecondary` / `textHint` (both ≥ 4.5:1).
  - **Colour roles:** new code uses the role tokens at the top of `AppColors`: `primary` / `primaryLight` / `primaryDark` / `onPrimary`, `secondary` (gold text) / `secondaryFill` / `secondaryLight`, `background` / `surface` / `surfaceVariant` / `card` / `imagePlaceholder`, `textPrimary` / `textBody` / `textSecondary` / `textHint` / `textDisabled`, `border` / `borderStrong` / `divider`, `success` / `warning` (icons) + `warningText` / `error` / `info` / `accent` (icons) + `accentText`, each with a `…Bg` tint, `like`, and `scrim` / `scrimLight` / `scrimStrong` / `photoScrim` / `shadow`. Don't add per-screen colours, `Color(0x…)` or `Colors.white/black` in screens (use `onPrimary` / `surface` / `shadow` / `scrim`). The special cases at the bottom of `AppColors` (logo, dashboard banner, video background, social brands) are not for reuse. Icon circles on a tinted card use `surface`. Checks: `test/app_colors_test.dart` (palette contrast), `test/contrast_test.dart` (every text and icon on every page), `test/goldens/` (19 key screens; regenerate with `flutter test --update-goldens test/goldens` after an intended visual change).
  - Touch areas: anything tappable is at least 48×48 (`core/widgets/tap_target.dart`: `TapTarget`, or `MinTapArea` inside an existing `GestureDetector` / `InkWell`). Small visuals keep their size.
  - Large system text: no fixed heights around text. Rows that must be fixed (carousels, grid captions) multiply their text part by `textGrowth(context)` (`core/utils/text_scale.dart`). The logo and the bottom bars cap text scaling (1.15× / 1.3×).
  - Not built yet: tag the control with `SoonBadge` and use `showComingSoon(context, what)` (`core/widgets/soon_badge.dart`).
  - Empty / error: `EmptyState` (icon, message, optional action) and `ErrorState` (what failed + Retry) from `core/widgets/state_views.dart`; the designer `DesignerMessage` uses the same look.
  - Forms: every field sets `keyboardType`, `textInputAction` (next / done that submits) and `autofillHints` where it applies. Editors with unsaved changes wrap their page in `DiscardGuard` and use `leaveForm` for their own Back button (`core/widgets/discard_guard.dart`).
  - Tablets and landscape: `AppFrame` (in `main.dart`'s `builder`) shows the app in a centred 600 px column.
  - Material widgets take their colours from `buildAppTheme()` / `appColorScheme` (built only from the `AppColors` role tokens). Don't pass colours to `FilledButton`, `Switch`, `Checkbox`, `Chip`, dialogs, etc. unless the design really differs; use `Theme.of(context).colorScheme` or the role tokens when you must.
  - The input theme sets only `border`, never `enabledBorder` / `focusedBorder`. Theme versions of those would draw over fields that use `border: InputBorder.none` inside their own box.
- **One mock database.** `MockBackend` holds every designer once (id, name, handle, photos, hours, services, collections, reels, posts). Home, search, feed, store page, portfolio and booking slots are all built from it, so **one id = the same designer on every screen**. Only `Mock…Repository` classes import it. To add mock content, add/edit a `MockDesigner` row there.
- **Shared state** that several screens must agree on lives in an app-wide `ChangeNotifier` store owned by `Services` (`FollowStore` today). Screens listen with `ListenableBuilder` / `addListener`. Changes are optimistic with rollback.
- **Following:** `features/user/following/` — `FollowRepository` (load / set), `MockFollowRepository` (in memory, starts from `MockBackend.initialFollowing`), `FollowStore`. The feed reads the same follow data, so "Designers You Follow" and the Following filter match the Follow buttons; the feed refreshes quietly when follows change.
- **Feed:** posts of all designers, newest first; Following = only followed designers; Trending = most liked; Bridal/Festive/Casual = tag match. Likes and saves go through `FeedRepository.setLiked/setSaved` (optimistic, rolled back on failure).
- **Search:** the mock matches every typed word against names, tags, categories and service titles (filler words such as "for", "near me", "stores" are skipped); nothing typed = every designer; no match = an empty list. Suggested terms come from a list of search phrases plus store names.
- **Home:** reel cards open the Reels tab at that reel (`AppRoutes.reelsAt(id)`), "See all" opens the Reels tab; Top/Nearby cards open that designer's store.
- Tests: `test/user_data_consistency_test.dart` (every card/post opens its own designer, two designers differ, unknown id is reported, follow on a store shows in the feed, refused follow rolls back, Following filter). Older tests now read their expectations from `MockBackend` instead of typed-in names.
- Still session stand-ins (not backend data yet): `MockSession` (name, city, unread count, avatar), wishlist hearts.

## Dynamic data rule (backend-ready)

Nothing that comes from the backend is hard-coded in a widget.
- **Pictures** (reel thumbnails, designer photos, booking thumbnails, avatar, reels-button thumbnail): every model holds a plain `…Url` string and the UI renders it through `AppImage` (`core/widgets/app_image.dart`). `http(s)://` → `CachedNetworkImage` (disk cache, placeholder, error fallback). `assets/…` → bundled file, which only the mock repositories use. Switching to the real backend therefore needs **no screen change**: the repository just returns real URLs. Static brand art (welcome photo, wave, leaves, promo banner, profile header backdrop) stays as bundled assets.
- **Numbers and dates** are stored raw in the models (`views`, `rating`, `reviewCount`, `distanceKm`, `walletBalance`, `wishlistCount`, `bookingCount`, `startAt`/`endAt`) and turned into text only by `core/utils/formatters.dart` (`compactCount`, `reviews` with singular/plural, `distance`, `date`, `timeRange`, `rupees`, `countOrEmpty`, `titleWithCount`).
- **Counts in titles** like "Upcoming Bookings (2)" are `items.length` of the list actually shown, so they change when data changes (e.g. an empty response gives "(0)").
- **Conditional UI follows data**: "Complete your profile" banner only while `UserProfile.profileCompletion < 1`; notification dot only while unread count > 0 (`NotificationBell`); "See all" only when a section has items; empty-text per section; sections on Home hide when their list is empty.
- **Layout is not fixed-height around text** (promo banner grows with content; titles ellipsize), so longer backend strings or larger text scale do not overflow.
- Profile data now comes through `ProfileRepository` → `MockProfileRepository` (`fullyPopulated` / `simulateError` flags), like bookings and home.
- Tests: `test/dynamic_data_test.dart` covers formatters, `AppImage` source switching, bookings counts (incl. empty/error, no cancel / reschedule) and profile (new vs populated account).

## Images: three kinds, three rules
| Kind | Examples | Where it lives | How it renders |
|---|---|---|---|
| **Content** (from the backend) | reel thumbnails, designer/store photos, service & portfolio images, booking thumbnails, avatars | a `String? …Url` field on the domain model | `AppImage(model.url)` |
| **Changeable banners** (fixed, but the backend may replace them) | My Bookings promo, profile header, account-created banner, store-live hero, Reels nav button, services hero | `BannerSlot` in `core/content/app_banners.dart` (`defaultSource`: a CDN photo from `AppPhotos`, or a bundled asset: the profile header texture, the account-created banner `success_banner.png` and the services hero `services_hero.jpg`, restored to the original design pictures) | `BannerImage(BannerSlot.x)` (or `bannerImageProvider(slot)` for `DecorationImage`) |
| **Artwork photos** | help portrait | `AppPhotos` in `core/content/app_photos.dart` (Unsplash CDN URLs) | `AppImage(AppPhotos.x)` |
| **Brand art** (part of the design; changes only with an app update, never from the admin/backend) | logo, Get Started background, user login hero, designer login hero, role-choice cards (Continue as User / Designer), waves, leaves, auth illustrations, profile header texture | `AppImages` in `core/constants/app_images.dart` → `assets/images/` | `Image.asset(AppImages.x)` |

- **Reel videos** are real Pexels videos on `videos.pexels.com` (see Reel player). `android.permission.INTERNET` is declared in the main manifest so release builds can load CDN photos and videos.
- **Photos:** apart from the bundled Get Started and login artwork, every photo is a real photo on the Unsplash CDN (`images.unsplash.com`, Unsplash License: free for commercial use, no attribution required; each constant still credits the photographer and links the photo page). Mock content photos are in `core/mock/mock_media.dart` (`MockMedia`), used only by the `Mock…Repository` classes; a real backend sends its own URLs. URLs carry imgix sizing (`?w=…&q=80&auto=format&fit=crop`): 256 for avatars, 400–900 for cards, 1200 for banners.
- **Tests are offline.** `test/flutter_test_config.dart` gives the image cache a temp folder; Flutter tests block HTTP, so photos show their placeholder in tests and goldens. Upload tests use the small photos in `test/fixtures/`.
- **`AppImage` never fails** (`core/widgets/app_image.dart`): `https://` → disk-cached network image decoded at display size; `/uploads/x.jpg` → prefixed with `ApiConfig.mediaBaseUrl` (`--dart-define=MEDIA_BASE_URL=…`); `assets/…` → bundled; `null`, empty, `"null"`, malformed or host-less URLs → `fallbackAsset` if given, otherwise a neutral tile. Loading shows a placeholder, and a download error shows the fallback.
- **Every content image field is nullable** (`String?`), so a backend response without a picture still renders.
- **Banner overrides:** `main.dart` calls `AppBanners.refresh(repository)` once (fire and forget, never throws). The backend returns `{ "bookings_promo": "https://…", … }`; keys are `BannerSlot.key` (snake_case of the enum name). Missing, blank or broken URLs keep the slot default. To add a slot, add the enum value with its default (an `AppPhotos` URL or an asset) and use `BannerImage`. `TODO(confirm)`: swap `MockBannerRepository` for the real endpoint.
- **To change a fixed image:** change the `AppPhotos` URL, the `AppImages` file, or the `BannerSlot` default. No screen code changes.
- Designer uploads (portfolio, service images) are local `PickedImage` bytes (`Image.memory`) until published. Editing an existing store later will need those models to also carry the uploaded URL.
- Tests: `test/image_sources_test.dart`.

## Icons

All UI icons are Lucide (clean 24 px, 2 px stroke, consistent) instead of the Figma exports, which were inconsistent and sometimes broken. To add one:
1. `curl -o assets/icons/lucide/NAME.svg https://cdn.jsdelivr.net/npm/lucide-static@latest/icons/NAME.svg`
2. Add `static const String name = '$_dir/NAME.svg';` to `AppIcons`.
3. Use `AppIcon(AppIcons.name, size: 20, color: AppColors.textPrimary)`.
Filled variants (`star-filled`, `heart-filled`) are the same files with `fill="currentColor"`.
Widgets that take an icon (`AppButton`, `LabeledField`, nav items…) take the `AppIcons.*` path string.

## 5. Decisions & TODOs

- **Backend connection (Design Hub API).** Run with `--dart-define=USE_MOCK=false --dart-define=API_BASE_URL=<server>`. `core/network/api_client.dart` handles the token, refresh cookie, ngrok header and error messages. `Services.api()` = `Services.mock(auth: ApiAuthRepository, designerAuth: ApiDesignerAuthRepository)`: login, sign-up, email codes, password reset, session refresh/logout and the customer profile (`ApiUserAccountRepository`: Profile Setup and Edit Profile → `/api/profile`) and designer store setup (`ApiStoreSetupRepository`: photo uploads + `/api/designer/setup/complete`; after login `needsSetup()` opens Basic Info for a new store) are real so far. `ApiClient.upload` takes `UploadFile`s and sends the JPEG / PNG type. The designer's collections, portfolio, profile and posts / reels use `Api…Repository` classes over `ApiDesignerStore` (`GET /api/designer/store` + photo uploads). Response readers live in `core/network/api_json.dart`. `AppImage` loads `/api/…` pictures with the login token. A real designer's id falls back to the sample store in the mock (`MockBackend.currentDesignerId`). Designer sign-up returns a `SignupChallenge` (role designer) when the server emails a code; the shared code screen then leads to "under review". The API login hands its tokens to `Session.stageTokens`, and the screen's `Session.signIn(user)` takes them. Tests: `test/api_auth_test.dart`, `test/api_profile_test.dart`, `test/api_store_setup_test.dart`, `test/api_designer_store_test.dart` (fake server). What is connected and what is missing: BACKEND_GUIDE §2.1.

- **"Services" are called "Collections" on screen** (customer and designer). Only the visible text says Collection(s): the designer tab, Manage Collections, Add New Collection, the store's Our Collections, the booking page's Select Collection, help and FAQ text. Code names, files, routes (`/designer/services`), ids and the API (`DesignerService`, `Services.instance`) keep "service", so the backend fields are unchanged. "Terms of Service" stays. `AppButton` labels now shrink to fit instead of overflowing.

- **Booking switch (first launch: booking hidden).** `core/config/app_features.dart`: `AppFeatures.instance` (a ChangeNotifier) holds `FeatureFlags { booking }` from the backend (`AppConfigRepository`, `GET /app/config`, `Services.instance.appConfig`). `main.dart` restores the last saved answer (shared_preferences) before the first screen, then refreshes it from the backend at start and on every resume, so booking can be turned on **without an app update**. With no saved answer and no network it is off. The mock server says off; run with `--dart-define=FEATURE_BOOKING=true` to try booking on. Tests start with it on (`flutter_test_config.dart`); `test/booking_switch_test.dart` covers off.
  - While off, customers lose: Book Appointment (store footer keeps Get Directions), Book Now in the service popup, the "Has appointment availability" search filter, the Bookings tab (its slot shows **Coins** → My Wallet, so the bar keeps its shape), and booking notifications and their filter chip.
  - Designers lose: the Bookings tab, Upcoming Bookings and the Total Bookings chart on the dashboard, My Availability (Quick Actions, All Actions, promo / tip cards that lead to it), Manage Bookings, Availability and Booking Calendar in My Profile, the Bookings tile in Analytics, Manage Bookings on Store Live, and booking notifications.
  - The router (`appRedirect` in `auth_guard.dart`, `refreshListenable: AppFeatures.instance`) sends any booking page (`/book/…`, `/bookings…`, `/designer/bookings…`, `/designer/home/booking/…`, availability, calendar) back to Home while off. Widgets use `BookingFeature(builder: (context, on) => …)` so they update the moment the switch changes.
  - To hide another feature later, add a field to `FeatureFlags` and the backend JSON.

- `GoogleButton` now uses the real Google mark (Simple Icons, tinted dark). Ethnic/Indo-Western chips use Lucide `sparkles`/`gem` (Figma had placeholders).
- Cities list, login, and "Explore Designers" are placeholders until the repositories / home screens exist.
- Role guards and deep links are not wired yet (`app_router.dart` TODO).
- Auth is not behind Riverpod/repositories yet — add `domain` + `data` mock repositories when real auth flow is built.
- Skew on leaf artwork (≈2–5° in Figma) is ignored.
- Fonts: Geist/Inter/Instrument Serif in Figma replaced by Montserrat/Playfair per instruction.
- The mock iOS status bar (time, signal, wifi, battery) was removed from every screen; the real device status bar is used via `SafeArea`.
- Home search bar opens `/home/search` → results → designer profile. Filter button, bell, city chip and the designer "See all" links on Home are not wired yet (`// TODO(confirm)`); reel and designer cards are.
- Smoke test: `test/widget_test.dart` pumps every screen at 402×874 and checks there are no layout exceptions.