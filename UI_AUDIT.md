# DesignHub UI/UX audit

Phase 1 of the UI work: findings only, no app code changed. Covers all 55 routes on the user and designer sides.

## Status after the fixes (16 Oct 2026)

| Item | Status |
|---|---|
| C1 Large text | **Fixed.** No overflow on any screen at 1.3× / 1.5× text (360 px and 402 px). Bottom-bar labels stay on one line |
| C2 Designer booking actions | **Not changed**, as instructed. Designer Booking Details page untouched |
| H1 Contrast | **Fixed.** Gold text and links use `AppColors.goldText` (5.0:1); 30 grey/red text colours darkened to ≥ 4.6:1. Disabled days / locked steps left lighter on purpose (exempt) |
| H2 Tap targets | **Fixed** on the main screens (automated check passes); small icons keep their look with a 48 px touch area |
| H3 Tablet / landscape | **Fixed** with a centred 600 px column (`AppFrame`); store landscape overflow fixed |
| H4 "Coming soon" | **Fixed** for the visible ones: Google sign-in, Directions (3 pages), View Details, Map View, Gift Cards, Two-step / Login Activity / Data & Privacy, Chat with Us, designer About Me / Skills, View Analytics, service View. Menus and sheets (post options, reel editor tools, store-live buttons) still use a snackbar |
| H5 Design system | **Partly:** a real `ThemeData`, `goldText`, shared tap-area / empty / error / soon / discard widgets. The full token migration is Phase 2 |
| H6 Forms | **Fixed:** Next / Done between fields and Done submits on login, sign-up and both change-password pages; keyboard types and autofill added; sign-up hints no longer look like typed text |
| M1 / M2 Empty and error states | **Fixed** on user Home, Bookings, Feed and every designer message: icon, message, action / Retry |
| M3 Back controls, M10 bar styles | **Not changed:** redesigns, awaiting your decision |
| M4 Unsaved changes | **Fixed** on designer Edit Profile and both Change Password pages. Store setup steps not changed |
| M5 Tap to call / email | **Not changed** (part of C2) |
| M6 / M7 Labels | **Fixed:** terms checkboxes, picker fields; "Back Back" double reading fixed |
| M8 Service form at 360 px | **Fixed** |
| M9 Tiny text | **Fixed:** nothing below 10 px |
| L1 1 px overflows | **Fixed** |
| L3 Past days | **Fixed:** crossed out as well as faded |
| L4 Unread notifications | Already bold and announced as "Unread"; no change |
| L5 Material theme | **Fixed:** brand colours for dialogs, snackbars, sheets, switches, text buttons |

Before / after screenshots: `docs/ui_audit/*.png` (before) and `docs/ui_audit/after/*.png`.

These checks now run with every `flutter test` in `test/screen_sweep_test.dart`: large text 1.3× / 1.5× at 360 px on every screen, phone and tablet landscape, and the 48 px tap-target and labelled-control guidelines on 16 main screens.

## How this was checked

- **Code scan** of all 198 Dart files for colours, text styles, spacing, radii, buttons, form settings, confirmations and placeholders.
- **Layout run** of every route in a test harness: 360×780 phone, 430×932 large phone, text at 1.3× and 1.5× (at 402 and 360 wide), 16 key screens in phone landscape (874×402) and tablet landscape (1280×800), and 14 form screens with a 300 px keyboard open. 320 px, 402 px and 800 px tablet portrait were already covered by `test/screen_sweep_test.dart`.
- **Accessibility run** of Flutter's three guidelines (48 px tap targets, labelled tap targets, text contrast) on 16 key screens. The contrast check samples rendered pixels and under-reads thin fonts, so every contrast number below was recalculated from the actual colour values.
- **Screenshots** of the worst cases are in `docs/ui_audit/`.

Not checked: real devices, a real screen reader, notches on physical hardware, and the Android back button outside the test harness.

## What is already good

- **One icon set:** Lucide everywhere; only 2 Material icons in the whole app.
- **Two font families**, applied through `AppText.heading` / `AppText.body` (790 uses; only 6 raw `TextStyle`s).
- **Normal text size holds up** at 320, 360, 402 and 430 px wide and on tablet portrait: no overflow on any screen.
- **Keyboard:** none of the 14 forms overflow with the keyboard open.
- **Every data screen** has loading, empty and error states.
- **Destructive actions are confirmed:** logout (both sides), delete service, delete post/reel, delete portfolio category or image, remove blocked time, delete address, delete account. Unsaved-changes prompts exist on 8 editors.
- **One brand:** both sides share the cream background, dark green, gold, Playfair headings and Montserrat body text.

---

## Critical

**C1. Larger system text breaks the Home page and sign-up.** At 1.3× text (a common Android setting), Home and Sign Up overflow. At 1.5×, Feed, designer Portfolio and My Availability break too, and the bottom-bar labels wrap mid-word ("Bookin / gs") or truncate ("Booki…", "Portf…"). See `docs/ui_audit/text150_home.png` and `text150_designer_portfolio.png`.

| Where | Cause | Fix |
|---|---|---|
| Sign Up / Login fields (`auth_form_widgets.dart:199`) | Fixed-height box around label + input | Let the field grow (`minHeight`, not `height`) |
| Home reel cards (`home_cards.dart:27`) | Card height is fixed at 190 / 330 | Size from content, or scale the caption |
| Feed "Designers you follow" (`user_feed_screen.dart:464`) | Fixed row height | Size from content |
| Designer Portfolio tiles (`my_portfolio_screen.dart:435`) | Caption under a fixed tile | Size from content |
| My Availability rows (`my_availability_screen.dart:722`) | Fixed row height | Size from content |
| Both bottom bars | Labels in a fixed 64 px slot | Allow one line, ellipsis, or cap the label size at about 1.2× |

**C2. Designers cannot act on a booking.** Every booking arrives already "Confirmed". Booking Details has no Accept, Decline, Complete or Cancel action, and the client's phone and email are plain text, not tappable. The "designer accepts booking" flow does not exist. Both buttons on that page, View Profile and Edit Notes, only show "coming soon".
*Fix:* this is a product decision and needs data-layer support, so it is outside the "no logic changes" rule. The UI-only part is making phone and email tap to call or email (the app already has `ContactLauncher`). Decide whether bookings need approval.

## High

**H1. Low-contrast text on key actions** (WCAG AA needs 4.5:1; calculated from the real colours):

| Colour | Used for | Ratio |
|---|---|---|
| `goldSoft` #D1AF84 on page | Bookings "See all" | **1.9** |
| `goldLabel` #C59D5F | Labels | **2.4** |
| `goldBright` #C29B38 on page | Home "See all" links | **2.4** |
| `taupe` #8C857B on page | Home subtitle, empty-state text | **3.4** |
| `gold` #A47E3B | "STEP 2 OF 4" labels, "Forgot password?" | **3.5** |
| `feedMuted` #768187 | Feed meta text | **3.7** |
| `slate` #6E7A77 | Bookings subtitle | **4.1** |
| `boulder` #757575 | Search placeholder | **4.3** |

*Fix:* one darker gold for text (#8A6420 reaches 5.0:1 on the page background) and one muted grey of at least 4.5:1. Keep the light golds for fills and icons only.

**H2. Tap targets below 48×48** on every key screen:

| Control | Screens | Size |
|---|---|---|
| Notification bell | Designer top bar | 30×30 |
| "Change photo" camera | Profile | 26×26 |
| Profile avatar | Feed | 32×32 |
| "‹ Back" links | Designer pages | 60×36 |
| Back arrow | Search | 36×44 |
| City selector | Home | 128×21 |
| Explore Designers | Bookings | 147×32 |
| Follow | Store | 87×40 |
| Text fields | Login, Sign Up | Focusable area only the text line (~27 px), though the box looks 44 px |

*Fix:* keep the look but add padding or a `ConstrainedBox(minWidth: 48, minHeight: 48)` around the tap area. Make the whole field box focus the input.

**H3. Tablet and landscape look stretched.** There is no maximum content width: login fields are 1,240 px wide, the bottom bar spreads its 5 tabs across the screen, and Home cards sit in a row with empty space to the right (`docs/ui_audit/tablet_home.png`, `tablet_login.png`). The store page also overflows by 11 px in phone landscape.
*Fix:* one `ContentWidth` wrapper (max about 560 px for forms, 900 px for lists, centred), and cap the bottom bar width.

**H4. "Coming soon" looks broken, not intentional.** 59 buttons look fully active and only show a snackbar when tapped. Visible ones include:
- Directions on the store, Book Appointment and Confirmed pages
- View Details on user bookings
- My Gift Cards
- Continue with Google
- View Profile / Edit Notes on designer booking details

*Fix:* either hide them until they exist, or show them dimmed with a small "Soon" tag so the state is visible before tapping. Using one shared helper for this would also make the 59 consistent.

**H5. No design system behind the screens.** This is the root cause of the inconsistency.

- **Colours:** `AppColors` has 380 constants with 355 distinct values, named per screen (`settingsGreen`, `passwordGreen`, `historyGreen`, `acctGreen`…). That includes 27 near-identical dark greens (#003E2D to #16352B), 11 near-identical creams, 14 reds and 6 golds.
- **Theme:** the `ThemeData` is a 6-line seed theme and is read once (`Theme.of` used in 1 place), so Material widgets (dialogs, snackbars, switches, pickers) don't match the custom screens.
- **Text sizes:** 31 different font sizes, about 96 uses below 11 px (8, 8.6, 9, 9.5, 10, 10.5).
- **Corners:** 27 different radii.
- **Spacing:** 510 hand-written `EdgeInsets`.
- **Buttons:** 38 separate button widgets; the shared `AppButton` is used on only 11 screens.

*Fix:* Phase 2 as you described: about 25 semantic colours, a type scale of about 8 sizes, a spacing scale, 4 radii, and shared buttons, fields, cards and states.

**H6. Forms don't move to the next field.** The login and sign-up fields have no Next/Done action, so the keyboard's action key does nothing useful and each field must be tapped. 9 of 27 fields have no keyboard type set: the Book Appointment note, profile-setup name, help search, portfolio rename and unavailable-time note among them.
*Fix:* `textInputAction: next` on every field but the last (`done`, which submits). Set `keyboardType` and `autofillHints` on all fields.

## Medium

| # | Screen | Issue | Suggested fix |
|---|---|---|---|
| M1 | User Bookings, Home, Feed, store Posts/Reels, user Portfolio, designer Dashboard | Empty states are a line of grey text with no action ("No upcoming bookings", "No designers near Bangalore yet.", "No posts here yet.") | One `EmptyState` (icon, message, button): "Explore designers", "Change location", "Follow designers" |
| M2 | User Home, Bookings, Search | Error text is just "Something went wrong." while the designer side says "Could not load your bookings." | Same `ErrorState` everywhere: what failed + Retry |
| M3 | Whole app | Four different back controls: arrow (sign-in), chevron (account pages), "‹ Back" text link (designer), round icon buttons (store, portfolio) | One back button style per kind of page |
| M4 | Designer Edit Profile, Change Password (both sides), store setup forms | No unsaved-changes prompt (8 other editors have one) | Add the same `PopScope` prompt |
| M5 | Designer Booking Details | Client phone and email not tappable (see C2) | Tap to call / email |
| M6 | Sign Up | Terms checkbox has no screen-reader label | `Semantics(label: 'Accept terms')` |
| M7 | Add / Edit Service | Image upload area has no screen-reader label | Label it "Add photos" |
| M8 | Add / Edit Service at 360 px | Row overflows by 8 px on the right | Let the row wrap / flex |
| M9 | Many cards and tags | Text at 8–10 px (step labels, tags, meta lines) is hard to read | Minimum 11 px body, 10 px only for badges |
| M10 | User and designer bars | The bars look like two different apps (floating capsule with raised Reels vs flat bar with mint pills); headers differ too | Share one bar style and one header; keep the Reels button |

## Low

| # | Screen | Issue | Suggested fix |
|---|---|---|---|
| L1 | Designer Notification Settings, Delete Account at 1.5× text | 1 px overflow | Remove the fixed height |
| L2 | Login (both sides) | "Test account (tap to fill)" box | Already hidden when `USE_MOCK=false`; no action |
| L3 | Book Appointment | Past days are greyed out only by colour | Also strike through or hide them |
| L4 | Notifications | Unread state shown by a dot (colour) | Also bold the title |
| L5 | Whole app | Material dialogs, snackbars and switches use the seed theme colours | Fixed by the Phase 2 theme |

## Dark mode

Not supported: there is no `darkTheme`, and every screen hardcodes light colours (380 named colours, 229 uses of `Colors.white`, and light-cream artwork in several headers).

- **Before Phase 2:** touching about 200 call sites one by one. Not worth it.
- **After Phase 2:** screens read about 25 semantic colours, so dark mode becomes defining a dark value for each, fixing the leftover `Colors.white` uses, and checking the artwork. My estimate is 3–5 days after Phase 2, plus golden tests in both modes.

## Taps for key flows (from Home or the first screen)

| Flow | Taps | Note |
|---|---|---|
| Sign up (user) | 7 + typing | Welcome → Get Started → User → Continue → "Sign Up" link → form → profile setup → Explore. The login page sits in the middle of sign-up; offering "Sign up" on the role page saves 1 tap |
| Find a designer | 2 + typing | Search bar → result |
| Book an appointment | 5 from Home | Designer → Book Appointment → time → Confirm. Good |
| Designer adds a service | 3 + form | Services tab → Add New Service → fill → Save |
| Designer accepts a booking | Not possible | See C2 |

## Top 10 improvements for the effort

| # | Change | Fixes | Effort |
|---|---|---|---|
| 1 | Darker gold and grey for text, links and labels | H1 (the 5 failing gold/taupe colours are used in 55 places) | Small: colour values only |
| 2 | Remove fixed heights on fields, cards, tiles and bar labels | C1 large-text breakage on 7 screens | Small–medium |
| 3 | `textInputAction` / `keyboardType` / `autofillHints` on all fields | H6 | Small |
| 4 | 48 px tap areas on bells, avatars, back links and small buttons | H2 | Small |
| 5 | Make "coming soon" items visibly "Soon" or hide them | H4 | Small |
| 6 | Shared `EmptyState` / `ErrorState` with an action button | M1, M2 | Small–medium |
| 7 | Tap-to-call / email on designer Booking Details | Part of C2 | Small |
| 8 | Max content width for tablet and landscape | H3 | Medium |
| 9 | Phase 2 tokens: semantic colours, type scale, radii, spacing, real `ThemeData` | H5, M3, M9, L5; makes dark mode possible | Medium–large |
| 10 | Decide the booking approval flow (Accept / Decline / Complete) | C2 | Needs product decision + data layer |

Items 1–7 change no app logic and almost no layout. They can be done before Phase 2 or alongside it.
