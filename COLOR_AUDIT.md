# Colour audit

_Step 1 of the colour clean-up (2026-10-16). Nothing in the app has been changed yet. This document records what `lib/` uses today and proposes which colours to keep._

## Status

| Step | State |
|---|---|
| 1. Audit | Done (this document). |
| 2. Role palette | Done. The role tokens are at the top of `lib/app/theme/app_colors.dart` (kept in `lib/app/theme/` beside the theme, not moved to `lib/core/theme/`). The legacy `border` and `successBg` were renamed `authBorder` and `authSuccessBg` (same values) to free the role names. Contrast is tested in `test/app_colors_test.dart`. |
| 3. Theme | Done. `app_theme.dart` builds a full `ColorScheme` (`appColorScheme`) and `ThemeData` from the role tokens only: app bar, navigation bar, bottom nav, tabs, filled/elevated/outlined/text/icon buttons, FAB, inputs, text selection, checkbox, radio, switch, slider, chips, cards, list tiles, dividers, dialogs, bottom sheets, popup menus, snackbars, tooltips, badges, progress indicators, date and time pickers. Light only; the app has no dark mode, so none was added. Tested in `test/app_theme_test.dart`. |
| 4. Replace hard-coded colours | Done. Every screen uses the role tokens; the 384 per-screen tokens were deleted. No `Color(0x…)` or Material `Colors.*` remains outside `app_colors.dart` except `Colors.transparent`. 110 files changed, 62 of them screens. Appendix D lists where each old token went. |
| 5. Contrast pass | Done. `test/contrast_test.dart` checks every text and icon on every page against the colour behind it, with normal, empty and error data. 6 fixes, listed below. |
| 6. Verify | Done. `flutter analyze` is clean and all 385 tests pass. Goldens for 19 key screens are in `test/goldens/` (before/after copies in `docs/color_audit/before` and `after`). Dark mode was declined, so it was not added. |

**Result:**

| | Before | After |
|---|---|---|
| Colour tokens | 384 | 41 role tokens + 11 special cases |
| Distinct values | 359 (+37 raw values in screens) | 37 in the palette + 11 special cases |
| Raw `Color(0x…)` in screens | 47 | 0 |
| Material `Colors.white/black…` | 251 | 0 (`Colors.transparent` only) |
| Dark greens for primary buttons | 31 | 1 (`primary #123D2F`) |
| Secondary-text greys | 44 | 1 (`textSecondary #66665F`) |

**Step 4 notes:**
- **Mapping:** done per role group (Appendix D). Lines became `border`, or `divider` when drawn as a 1 px rule or inside a `Divider`. White became `onPrimary` for text, icons and borders on dark, and `surface` for fills. Black overlays became `shadow` (≤ 15 %), `scrim` (< 50 %) or `scrimStrong`.
- **Icon circles:** seven icon circles had a slightly stronger tint than the card behind them (delete account, account deleted, change password, contact support, profile delete row). Both shades merged into the same tint, so these circles are now `surface` (white), which keeps the icon visible.
- **Upload zone and editor chip:** both matched the info-blue rule because of a slightly cool tint, but carry no "info" meaning, so they use `surfaceVariant`.
- **One button colour:** `AppButton`, the empty/error-state button, the selected role card, the designer sign-up button, the selected profile-setup options and `AppCheckbox` used `#0C2219`; they now use `primary` like every other primary button.
- **Kept as special cases (bottom of `app_colors.dart`):** the logo glow and inner disc, the designer dashboard's brown banner and its shading, the reels video background, and the Instagram / Facebook / Pinterest colours.

**Step 5 contrast fixes (only the shade changed):**

| Where | Before | After |
|---|---|---|
| "Sponsored" badge (home, search) | white on `#C8912F` = 2.8:1 (was 2.6:1 before Step 4) | white on `secondary #8A6420` = 5.4:1 |
| "Submitted!" (verification) and "Live!" (store live) headings | `#C8912F` on the page = 2.6:1 | `secondary` = 5.0:1 |
| Verification: check badge, "view" arrow, pending clock icon | gold fill, 2.4–2.8:1 | `secondary`, ≥ 4.7:1 |
| Store-setup step numbers | `textHint` on mint = 4.41:1 | `textSecondary` = 5.05:1 |
| Disabled month arrows (book appointment, unavailable days) | 30 % green / border colour, 1.3–1.8:1 | `textDisabled`, the disabled role (3.4:1, easier to see) |

**Exempt and documented:** rating stars stay gold (2.4–2.8:1). They always sit next to the rating number, so they are decorative under WCAG 1.4.11. Disabled text uses `textDisabled` (3.1:1), which WCAG exempts. Placeholders use `textHint` (≥ 4.7:1 on fields), and unselected tabs and nav labels use `textSecondary` (≥ 5:1).

**Step 3 notes:**
- **Bug fixed:** the old theme set `focusedBorder`. Flutter copies that onto every field without its own, so fields that draw their own box (`border: InputBorder.none`, about 20 of them) got a second dark green outline inside the box while focused. The theme now sets only `border`, which those fields override.
- **Side effect:** the Book Appointment notes field has no base border, so it now inherits the themed outline layout, which made it 42 px tall. It got `constraints: minHeight 48` to stay a full tap target.
- **Visible now:** dialogs that don't set their own colour (post/reel editor discard and delete, portfolio dialogs, reel report) change from cream to white with a 35 % scrim. Theme progress indicators, switches and text buttons change from `#0C2219` to `#123D2F`. Snackbars are unchanged (`primaryDark` = the old `forest`).
- **Not affected yet:** most screens still pass explicit legacy colours to their Material widgets (for example `FilledButton.styleFrom(backgroundColor: AppColors.portfolioTeal)`). Step 4 removes those so the theme takes over.

**Step 2 change from the proposal:** the violet accent did not reach 4.5:1 on its own tint (4.4:1), so it is split like warning: `accent #7B55D9` for icons, and `accentText #5826AE` (the app's existing booking-request violet, 8.5:1) for text.

## 1. What's there today

| | Count |
|---|---|
| Named tokens in `AppColors` (`lib/app/theme/app_colors.dart`) | **384** |
| Distinct colour values behind those tokens | **359** |
| Tokens never used | 8 (`gold`, `goldLabel`, `goldSoft`, `cararra`, `twine`, `sheetBackdrop`, `portfolioToggleSub`, `acctTintStrong`) |
| `AppColors.*` references in screens/widgets | 1773 |
| Raw `Color(0x…)` written straight into screens | 47 uses, 37 values, 24 files |
| Material `Colors.*` | 273 (`white` 236, `transparent` 22, `black` 13, `black12`/`black26` 2) |
| `.withValues(alpha:)` tints | 41 (mostly black/white scrims) |
| `ThemeData` / `ColorScheme` | one light theme in `app_theme.dart` (primary `forest`, secondary `goldText`, error `danger`) |
| Dark mode | **none** |

**Main problem:** the palette was copied from Figma one screen at a time, so each screen got its own tokens (`acctInk`, `calGreen`, `editorMuted`, `historyGreen`, …). The app uses only about 6 visual roles, but there are 359 values behind them:

| Family | Values | Uses | What they are |
|---|---|---|---|
| Dark greens / near-blacks | 57 | 689 | brand fills, headings, body ink |
| Light neutrals | 150 | 415 | page backgrounds, cards, chips, tints, light borders |
| Mid greys | 53 | 343 | secondary text, hints, captions |
| Reds | 27 | 101 | errors, delete, required stars, likes, badges |
| Status / category colours | 20 | 89 | booking status, notification icons, dashboard tiles |
| Mid borders | 25 | 56 | input and card outlines |
| Mid greens | 15 | 56 | success, "completed", "verified" |
| Golds | 7 (+3 unused) | ~60 incl. `goldText` | brand accent: links, stars, dividers, badges |

## 2. Brand colours (from buttons, headers and highlights)

| Role | Value | Evidence |
|---|---|---|
| **Brand green** | `#123D2F` (`bush`) | Most-used colour in the app (127 uses in 13 features). It is the most common fill behind white button text and is used on both the user and designer sides. |
| Deep green (ink) | `#0C2219` (`forest`) | `AppButton` default, theme `primary`, logo, and headings on the auth screens. 15.6:1 on the page. |
| Gold accent | `#8A6420` (`goldText`) for text, `#C8912F` (`brandy`) for fills | `goldText` handles links and eyebrows (31 uses, 5.0:1). `brandy`, `goldBright`, `goldLight` and `goldDark` handle dividers, stars, dots and the logo. |
| Page background | `#F9F7F3` (`paper`) | Most-used background (64). It is visually identical to `pageBg`, `cream`, `creamWarm`, `panelBg` and about 10 more (ΔE < 2). |
| Cards | `#FFFFFF` | Most cards are white. |

**Brand green split:** the designer screens each use their own dark green for the same primary button. There are 31 variants between `#003E2D` and `#0F3730`, for example `portfolioTeal #00423A`, `unavGreen #004D3F`, `panelTeal #004F48`, `editGreen #063D32` and `calGreen #063C2E`. This is the main reason the user and designer sides look like two apps.

## 3. Near-duplicate groups and proposed keeper

ΔE is the perceptual colour difference. Below ~2.3 most people can't see a difference, and below ~5 only side by side.

| # | Group (uses) | Max ΔE | Keep | Notes |
|---|---|---|---|---|
| 1 | **Brand greens:** `bush` 127, `greenInk/notifInk` 83, `tealDeep` 42, `portfolioTeal` 19, `unavGreen` 19, `profileHeader/profileInk` 18, `supportInk` 17, `historyGreen` 12, `pineInk` 12, `pine` 11, `settingsGreen` 11, `deleteInk` 11, `editGreen` 10, `panelTeal` 9, `servicesGreen` 9, `passwordGreen` 9, `calGreen` 9, `emeraldDeep` 7, `detailsGreen` 7, `pineDeep/deepFir` 6, `tagTeal` 6, `serviceFormTitle` 6, `deletedGreen` 5, `articleInk` 5, `portfolioInk` 5, `forestDeep` 4, `navLabelActive` 2, `como` 2, `chipTeal` 2, `galleryInk` 2, `acctSection`, `acctSave`, raw `#024C43`, `#0A2D27`, `#18332C` | ~9 | **`#123D2F`** | One primary for every filled button, active tab, selected chip and brand heading. |
| 2 | **Ink (headings / strong text):** `forest` 47, `acctInk` 26, `editorInk` 19, `portfolioFormInk #1A1A1A` 12, `textStrong/calInk #111111` 10, `feedInk` 9, `inkSoft/unavInk #1F2937` 7, `editInk` 7, `sheetInk` 7, `heavyMetal` 6, `serviceFormInk` 6, `inkDeep` 6, `ink` 5, `inkMoss` 5, `servicesInk` 4, `charcoal/mineShaft` 4, `panelNavy` 3, `passwordInk` 3, `historyInk`, `settingsInk`, `supportDark`, `profileRowInk`, `reelBackground`, raw `#0A231C`, `#111111`, `#252017` | ~12 (navy/charcoal outliers) | **`#0C2219`** | All headings and primary text. The navy (`acctInk #0C192A`, `panelNavy`) and pure greys (`#111111`, `#1A1A1A`) are the visible outliers; they would turn slightly green-black. |
| 3 | **Body text (darker grey):** `fuscous #4A4A48` 9, `articleBody #4A5D54` 5, `supportBody #4A5568` 4, `acctBody #283D4B` 3, `tagText/tagTextStrong`, `chipStoneText`, `portfolioSubtitle` | ~10 | **`#4A4A48`** | Long paragraphs (articles, descriptions). 8.2:1. |
| 4 | **Secondary text (mid grey):** 44 values from `#52665E` to `#746E66`: `stormDust` 30, `taupe` 29, `#666666` 29, `acctMuted` 25, `mutedGrey` 18, `availMuted` 15, `flint` 14, `serviceFormMuted` 13, `grey70/dove` 11, `graySage` 10, `historyMuted` 10, … | ~14 (blue-greys `acctMuted`, `settingsMuted`, `supportMuted`, `editorMuted` vs warm greys) | **`#66665F`** | Captions, meta, labels. 5.4:1 on the page and 5.0:1 on tinted chips, so it passes everywhere. The blue-greys only appear in user Account and designer Settings/Support/Editor; merging them makes those screens match the rest. |
| 5 | **Hint / placeholder:** `mutedWarm #726E65`, `taupe #746E66`, `placeholderSage`, `feedHint`, `lemon` | ~4 | **`#746E66`** | 4.7:1 on the page and 5.0:1 on white fields. |
| 6 | **Disabled / off:** `calFaint #8C8C8C`, `availOff #8C918D`, `stepGreyText #97A49E`, `unavFaint #9CA3AF`, `calBlocked #A8A8A8`, `dashedMoss`, raw `#B9B7B2`, `#BDBBB6` | ~12 | **`#8C8C8C`** | Disabled is exempt from WCAG but still visible (3.1:1). |
| 7 | **Page background:** `paper #F9F7F3` 64, `panelBg/portfolioPageBg` 16, `pageBg/creamSoft` 12, `chipBg/editBg` 12, `acctBg` 11, `creamWarm/calBg` 10, `cream` 9, `springWood` 9, `cardBg` 8, `vistaWhite` 6, `editorBg/ivory` 4, `serviceFormBg`, raw `#F9F5EF`, `#F8F7EF`, `#FAF8F5`, `#FAF9F6`, `#FAF5EB` | < 2.5 | **`#F9F7F3`** | Invisible change. |
| 8 | **Surface variant (warm fill: chips, search box, placeholders):** `tagFill #F3EFE7`, `sandCard`, `pampas`, `altPanel`, `searchSand`, `chipStone`, `merino`, `sandFill`, `openButton`, `notifChip`, `chipInactive`, raw `#F1EFEA`, `#ECE8E0`, `#E9E2D8` (image placeholder ×5) | ~6 | **`#F3EFE7`**, with `#E9E2D8` kept as `imagePlaceholder` | The image placeholder is darker so it reads as "image loading". |
| 9 | **Primary light (mint tint: selected nav, selected chip, icon circles):** `chipMoss #EBF1EE` 11, `mintHalo/availLine` 8, `acctTint` 7, `navActive`, `portfolioTint`, `unavTint`, `articleTint`, `mist`, `settingsTint`, `stateIconBg`, `toolSelected`, `publishTint`, `viewBtnBg`, `profileRowIcon`, `passwordIconBg`, `deletedCircle`, `successCircle`, `mailIconBg`, `calendarBtn`, `altIconBg`, raw `#E9EEE9`, `#EEF4F0` | ~6 | **`#EBF1EE`** | Pale tint of the brand green. |
| 10 | **Border:** `satinLinen #E3DED2` 13, `border`, `borderWarm`, `borderTag`, `editLine`, `cardLine/serviceBorder`, `deleteCardLine`, `sandBorder`, `pampasBorder`, `fieldBorderWarm`, `borderIvory`, `settingsLine`, `acctLine`, `calLine`, cool greys `supportLine #E2E8F0`, `unavLine #E5E7EB`, `editorBorder`, `sheetBorder`, mint `availButtonLine`, `portfolioFormLine`, `borderMoss`, `profileLine`, `historyLine`, … | ~8 | **`#E3DED2`** | Card and input outlines. |
| 11 | **Divider (lighter than border):** `borderRow #F2EDE4`, `borderBell`, `menuBorder`, `feedDivider`, `notifDivider`, `availDivider`, `panelCardLine`, `dividerSand` | ~4 | **`#EFEBE4`** (`calLine`) | |
| 12 | **Strong border (inputs, toggles off, dashed drop zones):** `foggyGray #CFC9BB`, `sisal`, `moonMist`, `dropzoneBorder`, `uploadDash`, `switchOff`, `toggleOff`, `sheetHandle`, raw `#CFCBC3`, `#D9D5CC` | ~10 | **`#CFC9BB`** | |
| 13 | **Error / destructive:** `danger #B3261E` 12, `errorRed #C63F3F` 19, `acctDanger #E20000` 9, `editorDanger` 6, `deleteText`, `deleteRed`, `supportInfoRed`, `sheetDanger`, `cancelledText`, `warnTitle #990000`, `requiredStar`, `requiredRed`, `portfolioFormStar`, `serviceFormStar`, `byeHeart`, `inactiveText`, `cinnabar`, `notifRed`, `badgeRed`, `rose`, raw `#D64545` | ~20 | **`#B3261E`** | It is already `ColorScheme.error`. 6.1:1 on the page and 5.96:1 on its own tint, where `errorRed` is only 4.6:1. |
| 14 | **Error tint:** `roseBg/warnBg #FDF2F2`, `deleteBg`, `deleteIconBg`, `supportInfoBg`, `sheetDangerBg`, `acctDangerBg`, `cancelledBg`, `notifRedBg`, `warnIconBg`, `supportInfoIconBg`, `byeIconBg`, `acctDangerTint`, `deleteLine`, `warnLine`, raw `#F5E8E8` | ~8 | **`#FDF2F2`** | |
| 15 | **Success:** `successText #0F5132`, `articleGreen #0F5234` 15, `acctGreen #00543D` 23, `confirmedText`, `completedText`, `verifiedText`, `returningText`, `statusText`, `activeText`, `deletedBadge`, `calBooked`, `notifGreen`, `oceanGreen`, `emerald` | ~15 | **`#0F5132`** | 8.7:1. `acctGreen` is used as a button fill in user Account; that becomes brand green (group 1). |
| 16 | **Success tint:** `confirmedBg/verifiedBg #E8F5E9`, `successBg #D1E7DC`, `completedBg`, `emeraldBg`, `notifGreenBg`, `activeBg`, `returningBg`, `statusBg`, `tealBg`, `articleTintStrong`, `supportPhoneBg` | ~8 | **`#E8F5E9`** | |
| 17 | **Info:** `upcomingText #2B6CB0`, `notifBlue`, `blue`, `indigo` | ~10 | **`#2B6CB0`**, tint **`#EAF2FC`** (`upcomingBg`) | 5.1:1. |
| 18 | **Warning:** `copper #B46A17`, `copperChevron #A86A10`, `notifOrange #E07A1F`, `iconOrange #FF7900`, `rope #94651C`; tint `notifOrangeBg #FDF0E3`, `tilePeach`, `inactiveBg` | — | **`#B46A17`** for icons (3.9:1 ≥ 3:1), **`#94651C`** for warning text (4.7:1), tint **`#FDF0E3`** | No orange in the app is dark enough for text, so text uses the darker amber `rope`, which already exists. |
| 19 | **Gold accent:** `goldText #8A6420` 31 (text); `brandy #C8912F` 12, `goldBright #C29B38` 5, `diSerria #D9A94F`, `goldMuted #C59B63`, `goldDark #E2B65E` (fills, dividers, stars, dots); `goldLight #F5DFAD`, `zombie #E6CF9C`, `boneDark/bone/blobSand #E2D8BF…` (pale gold) | ~10 within each tier | **`#8A6420`** text · **`#C8912F`** fill · **`#F5DFAD`** light | `brandy` is used as **text** in two places at 2.6:1 (verification "resend" and store-live link); these move to `#8A6420`. |
| 20 | **Category accents (notification icons, booking request, dashboard tiles):** violet `notifViolet #7B55D9`, `iconViolet`, `purple`, `requestText #5826AE`; pink `iconRose`, `likeRed` | — | violet **`#7B55D9`** (4.7:1) + tint `#F0EBFC`; **`likeRed #FF3347`** kept only for the like heart / unread dot | They label kinds of item and aren't status colours. |
| 21 | **Overlays / shadows:** black @15/20/25/30/35/70 %, white @25/80 %, brand green @55/60/66 % on photos, shadows black @8 %, `#16352B` @3–4 %, `#2F352C` @4 %, `#0A2D27` @2 % | — | `scrim` black 35 %, `scrimStrong` black 70 %, `scrimLight` black 20 %, `photoScrim` brand @ 60 %, `shadow` brand-ink @ 6 % | Gradient end-stops (`@0%`) stay as `transparent` versions of the same token. |

## 4. Special cases to keep as-is

| Colour | Where | Why |
|---|---|---|
| Instagram `#E1306C`, Facebook `#1877F2`, Pinterest `#E60023`, "other" `#171515` | `designer/profile/.../social_icon.dart` | Third-party brand colours. |
| Brown gradient `#513422`@69 % → `#5C3B2C`@53 % → transparent | designer dashboard hero | Photo overlay matched to the hero image. |
| Logo inner fills `#FAF5EB`, `#F4F1E6` | `core/widgets/app_logo.dart` | Part of the logo artwork. |
| Welcome gold gradient `goldLight → goldDark` | `welcome_screen.dart` | Brand artwork; it would move to tokens but keep its look. |
| Reels (black background, white @80 % text, pills) | `reels/` | Full-screen video UI is dark by design. |

## 5. Summary of the proposal

- **About 359 values become about 35 role tokens:** primary, primaryDark, primaryLight, onPrimary, secondary (text/fill/light), background, surface/card, surfaceVariant, imagePlaceholder, textPrimary, textBody, textSecondary, textHint, textDisabled, border, borderStrong, divider, success/warning/error/info plus their tints, accent violet, like, and 4–5 overlays.
- **Biggest visible change:** the 31 per-screen brand greens collapse into `#123D2F`. Designer screens (portfolio, availability, services, settings, support) lose their teal-ish variants, and user Account loses its navy ink, blue-grey text and `#00543D` buttons. This is where the two sides start to look like one app.
- **Barely visible:** backgrounds, borders and the greys within each group are under ΔE 5.
- **Contrast:** every proposed text colour is ≥ 4.5:1 on the page, on white, and on every tint, except `textHint` on mint/warm tints (4.4:1). Step 5 handles that by using `textSecondary` for hints on tints.

## 6. Decisions needed before Step 2

1. **Primary:** `#123D2F` (`bush`) as `primary` and `#0C2219` (`forest`) as `primaryDark`/text. The alternative is the reverse (forest buttons everywhere, which makes them darker).
2. **Warning:** `#B46A17` for icons and `#94651C` for text (both already in the app).
3. **File location:** the prompt says `lib/core/theme/app_colors.dart`, but the palette and theme live in `lib/app/theme/`. Keeping `lib/app/theme/` avoids moving ~100 imports.
4. **Dark mode:** the app has none. Add a dark palette in Step 3, or skip it?
5. **Commits:** you told me earlier not to commit anything. This prompt says "commit after each step". Which applies?

## Appendix A: every token, by colour family

Columns: value · uses · token name(s) · where used (feature: count) · inferred role · contrast on the page background #F9F6F1.

### Dark greens (brand / ink) — 57 values, 689 uses

| Value | Uses | Token(s) | Where (feature: uses) | Role | Contrast on page |
|---|---|---|---|---|---|
| `#123D2F` | 127 | bush | designer/availability 32, user/designer_profile 25, designer/content 19, user/booking_flow 18 …+10 | accent | 11.2 |
| `#16352B` | 83 | greenInk, notifInk | user/designer_profile 23, user/discovery 16, user/booking_flow 14, shared/auth 8 …+5 | text | 12.3 |
| `#0C2219` | 47 | forest | core 14, user/auth 13, shared/auth 11, designer/auth 5 …+2 | accent | 15.5 |
| `#062F29` | 42 | tealDeep | user/discovery 35, core 4, user/shell 3 | category icon | 13.5 |
| `#0C192A` | 26 | acctInk | user/account 26 | text | 16.4 |
| `#12384A` | 19 | editorInk | designer/content 19 | text | 11.5 |
| `#00423A` | 19 | portfolioTeal | designer/portfolio 19 | category icon | 10.6 |
| `#004D3F` | 19 | unavGreen | designer/availability 19 | accent | 9.1 |
| `#0B3724` | 18 | profileInk, profileHeader | designer/profile 10, user/profile 8 | text | 12.3 |
| `#0F3730` | 17 | supportInk | designer/support 17 | text | 12.1 |
| `#0B3022` | 12 | pineInk | designer/store_setup 12 | text | 13.3 |
| `#0A3B2A` | 12 | historyGreen | designer/bookings 12 | accent | 11.7 |
| `#1A1A1A` | 12 | portfolioFormInk | designer/portfolio 9, designer/common 3 | text | 16.1 |
| `#0A2D27` | 11 | pine | user/bookings 9, core 2 | accent | 13.7 |
| `#073E31` | 11 | settingsGreen | designer/account 11 | accent | 11.2 |
| `#0E3025` | 11 | deleteInk | designer/account 11 | text | 13.3 |
| `#111111` | 10 | calInk, textStrong | designer/availability 8, user/profile 2 | text | 17.5 |
| `#063D32` | 10 | editGreen | designer/profile 10 | accent | 11.3 |
| `#004F48` | 9 | panelTeal | designer/dashboard 7, designer/common 2 | background / fill | 8.8 |
| `#003E2D` | 9 | servicesGreen | designer/services 9 | accent | 11.3 |
| `#004633` | 9 | passwordGreen | designer/account 9 | accent | 10.1 |
| `#101816` | 9 | feedInk | user/feed 7, user/designer_profile 2 | text | 16.7 |
| `#063C2E` | 9 | calGreen | designer/availability 9 | accent | 11.5 |
| `#1F2937` | 7 | inkSoft, unavInk | designer/bookings 3, designer/availability 3, shared/auth 1 | text | 13.6 |
| `#043327` | 7 | emeraldDeep | designer/store_setup 6, designer/common 1 | category icon | 12.9 |
| `#0B4A36` | 7 | detailsGreen | designer/bookings 6, designer/shell 1 | accent | 9.5 |
| `#1E2D27` | 7 | editInk | designer/profile 4, designer/common 3 | text | 13.3 |
| `#11252A` | 7 | sheetInk | designer/content 7 | text | 14.7 |
| `#092C1F` | 6 | inkDeep | designer/common 3, designer/store_setup 3 | text | 14.0 |
| `#052E21` | 6 | pineDeep, deepFir | designer/store_setup 4, user/designer_profile 2 | accent | 13.7 |
| `#1B1B1A` | 6 | heavyMetal | user/booking_flow 4, user/designer_profile 2 | secondary text | 16.0 |
| `#063E35` | 6 | tagTeal | user/feed 6 | category icon | 11.1 |
| `#091E1A` | 6 | serviceFormInk | designer/services 4, designer/common 2 | text | 16.1 |
| `#053E32` | 6 | serviceFormTitle | designer/services 6 | text | 11.2 |
| `#0C231C` | 5 | ink | user/auth 3, core 2 | text | 15.3 |
| `#182421` | 5 | inkMoss | designer/store_setup 3, designer/common 2 | text | 14.8 |
| `#044238` | 5 | deletedGreen | designer/account 5 | error / destructive | 10.6 |
| `#0F2D20` | 5 | articleInk | designer/support 5 | text | 13.8 |
| `#082D30` | 5 | portfolioInk | user/portfolio 4, designer/portfolio 1 | text | 13.6 |
| `#0E2F24` | 4 | forestDeep | core 2, user/auth 2 | accent | 13.4 |
| `#2B2B2B` | 4 | charcoal, mineShaft | designer/store_setup 3, user/designer_profile 1 | accent | 13.1 |
| `#1C2421` | 4 | servicesInk | designer/services 4 | text | 14.7 |
| `#111C30` | 3 | panelNavy | designer/dashboard 3 | background / fill | 15.8 |
| `#15201C` | 3 | passwordInk | designer/common 2, designer/account 1 | text | 15.5 |
| `#283D4B` | 3 | acctBody | user/account 3 | text | 10.5 |
| `#0F5132` | 2 | successText | user/auth 2 | text | 8.7 |
| `#053E2F` | 2 | como | shared/auth 2 | accent | 11.2 |
| `#043B2E` | 2 | navLabelActive | designer/shell 2 | text | 11.7 |
| `#1D2B22` | 2 | historyInk | designer/bookings 2 | text | 13.7 |
| `#0A251C` | 2 | settingsInk | designer/account 2 | text | 15.1 |
| `#1A202C` | 2 | supportDark | designer/support 2 | accent | 15.1 |
| `#0A493F` | 2 | chipTeal | user/feed 2 | background / fill | 9.6 |
| `#103438` | 2 | galleryInk | user/portfolio 2 | text | 12.4 |
| `#0B0F0D` | 2 | reelBackground | designer/content 1, shared/reels 1 | accent | 17.9 |
| `#0F1A13` | 1 | profileRowInk | designer/profile 1 | text | 16.5 |
| `#0B3937` | 1 | acctSection | user/account 1 | accent | 11.8 |
| `#0B4939` | 1 | acctSave | user/account 1 | accent | 9.6 |

### Golds / ambers — 4 values, 7 uses

| Value | Uses | Token(s) | Where (feature: uses) | Role | Contrast on page |
|---|---|---|---|---|---|
| `#C29B38` | 5 | goldBright | user/discovery 4, core 1 | accent fill | 2.4 |
| `#E2B65E` | 1 | goldDark | shared/auth 1 | accent fill | 1.8 |
| `#D9A94F` | 1 | diSerria | user/designer_profile 1 | accent fill | 2.0 |
| `#C59D5F` | 0 | goldLabel | unused | text | 2.3 |

### Greys / muted text — 53 values, 343 uses

| Value | Uses | Token(s) | Where (feature: uses) | Role | Contrast on page |
|---|---|---|---|---|---|
| `#66665F` | 30 | stormDust | user/designer_profile 13, user/discovery 9, user/booking_flow 7, designer/store_setup 1 | secondary text | 5.4 |
| `#746E66` | 29 | taupe | user/discovery 10, user/designer_profile 6, designer/content 4, user/portfolio 4 …+3 | secondary text | 4.7 |
| `#666666` | 29 | portfolioFormMuted, calMuted, textMuted | designer/portfolio 12, designer/availability 11, user/profile 5, designer/common 1 | text | 5.3 |
| `#69707D` | 18 | mutedGrey, unavMuted | shared/auth 5, designer/availability 5, designer/bookings 4, user/auth 2 …+2 | secondary text | 4.6 |
| `#5D635F` | 15 | availMuted, corduroy | designer/availability 14, designer/store_setup 1 | secondary text | 5.7 |
| `#6D6A5C` | 14 | flint | shared/auth 6, designer/auth 6, core 1, designer/store_setup 1 | secondary text | 5.0 |
| `#5D746F` | 13 | serviceFormMuted | designer/services 11, designer/common 2 | secondary text | 4.6 |
| `#707070` | 11 | grey70, dove | designer/store_setup 9, user/designer_profile 2 | secondary text | 4.6 |
| `#606C66` | 10 | graySage | designer/store_setup 6, designer/auth 2, designer/common 2 | secondary text | 5.1 |
| `#636E66` | 10 | historyMuted | designer/bookings 10 | secondary text | 4.9 |
| `#5A6B62` | 9 | mutedGreen | user/auth 8, shared/auth 1 | secondary text | 5.2 |
| `#66716F` | 9 | slate | user/bookings 6, core 3 | secondary text | 4.7 |
| `#4A4A48` | 9 | fuscous | user/discovery 4, user/designer_profile 3, user/booking_flow 2 | secondary text | 8.2 |
| `#66716D` | 8 | editMuted | designer/profile 7, designer/common 1 | secondary text | 4.7 |
| `#647083` | 8 | editorMuted | designer/content 8 | secondary text | 4.7 |
| `#726E65` | 7 | mutedWarm | shared/auth 4, user/auth 3 | secondary text | 4.7 |
| `#727068` | 7 | lemon | shared/auth 4, designer/auth 2, designer/store_setup 1 | secondary text | 4.6 |
| `#637471` | 7 | mutedMoss | designer/store_setup 6, designer/common 1 | secondary text | 4.6 |
| `#6F6F6F` | 6 | boulder | user/booking_flow 2, user/designer_profile 2, user/discovery 2 | secondary text | 4.7 |
| `#55685B` | 6 | profileText | designer/profile 6 | text | 5.5 |
| `#52665E` | 6 | deleteMuted | designer/account 6 | secondary text | 5.7 |
| `#5E737C` | 5 | panelMuted | designer/dashboard 5 | background / fill | 4.6 |
| `#616B66` | 5 | servicesMuted | designer/services 5 | secondary text | 5.1 |
| `#566560` | 5 | passwordMuted | designer/account 3, designer/common 2 | secondary text | 5.7 |
| `#4A5D54` | 5 | articleBody | designer/support 5 | text | 6.5 |
| `#64736C` | 5 | articleMuted | designer/support 5 | secondary text | 4.6 |
| `#8C8C8C` | 5 | calFaint | designer/availability 5 | secondary text | 3.1 |
| `#9CA3AF` | 5 | unavFaint | designer/availability 5 | secondary text | 2.4 |
| `#606F69` | 4 | mutedSage | core 2, user/auth 2 | secondary text | 4.9 |
| `#6D7169` | 3 | eyebrow | designer/store_setup 2, shared/auth 1 | secondary text | 4.6 |
| `#6A716D` | 3 | mutedStone | designer/store_setup 2, designer/common 1 | secondary text | 4.6 |
| `#97A49E` | 3 | stepGreyText | designer/store_setup 3 | text | 2.4 |
| `#5F6B66` | 3 | notifMuted | designer/notifications 3 | secondary text | 5.2 |
| `#6B716E` | 2 | placeholderSage | designer/common 1, designer/store_setup 1 | secondary text | 4.6 |
| `#555E59` | 2 | chipStoneText | designer/services 2 | background / fill | 6.2 |
| `#5E706A` | 2 | deletedMuted | designer/account 2 | secondary text | 4.9 |
| `#66726D` | 2 | deletedSoft | designer/account 2 | error / destructive | 4.6 |
| `#677075` | 2 | feedMuted | user/designer_profile 1, user/feed 1 | secondary text | 4.7 |
| `#6B7074` | 2 | feedHint | user/feed 2 | secondary text | 4.6 |
| `#6E6F79` | 2 | photoCount | designer/portfolio 1, user/portfolio 1 | secondary text | 4.6 |
| `#66706E` | 2 | sheetMuted | designer/content 2 | secondary text | 4.7 |
| `#69726E` | 2 | notifTime | designer/notifications 2 | secondary text | 4.6 |
| `#6B716D` | 2 | availSlotLabel | designer/availability 2 | text | 4.6 |
| `#8C918D` | 2 | availOff | designer/availability 2 | secondary text | 3.0 |
| `#A8A8A8` | 2 | calBlocked | designer/availability 2 | secondary text | 2.2 |
| `#5C564F` | 1 | tagText | user/discovery 1 | text | 6.7 |
| `#5A554F` | 1 | tagTextStrong | user/discovery 1 | text | 6.8 |
| `#706D67` | 1 | metaText | user/discovery 1 | text | 4.8 |
| `#A3B3AE` | 1 | dashedMoss | designer/store_setup 1 | border / divider | 2.0 |
| `#6F6F6A` | 1 | ironside | core 1 | secondary text | 4.7 |
| `#5A6B63` | 1 | navLabel | designer/shell 1 | text | 5.2 |
| `#6E6E77` | 1 | galleryCount | user/portfolio 1 | secondary text | 4.7 |
| `#7C7D7A` | 0 | sheetBackdrop | unused | secondary text | 3.8 |

### Greens / teals (accents) — 15 values, 56 uses

| Value | Uses | Token(s) | Where (feature: uses) | Role | Contrast on page |
|---|---|---|---|---|---|
| `#00543D` | 23 | acctGreen | user/account 23 | accent | 8.3 |
| `#0F5234` | 15 | articleGreen | designer/support 15 | accent | 8.6 |
| `#1E9E6A` | 3 | calBooked | designer/availability 3 | accent | 3.2 |
| `#1F7843` | 2 | completedText | designer/bookings 2 | text | 5.1 |
| `#10B981` | 2 | emerald | designer/bookings 2 | category icon | 2.4 |
| `#2E7D32` | 2 | verifiedText | designer/profile 2 | text | 4.8 |
| `#2E8B57` | 2 | notifGreen | designer/notifications 2 | accent | 3.9 |
| `#0E5A4D` | 1 | statusText | user/bookings 1 | text | 7.5 |
| `#4CAF7D` | 1 | oceanGreen | designer/store_setup 1 | accent | 2.5 |
| `#1B5E20` | 1 | confirmedText | designer/bookings 1 | text | 7.3 |
| `#0F5F49` | 1 | returningText | designer/bookings 1 | text | 7.1 |
| `#14B8A6` | 1 | teal | designer/bookings 1 | category icon | 2.3 |
| `#006B4D` | 1 | activeText | designer/services 1 | text | 6.1 |
| `#097969` | 1 | deletedBadge | designer/account 1 | error / destructive | 4.9 |
| `#1E544D` | 0 | portfolioToggleSub | unused | accent | 8.0 |

### Reds (error / danger / like) — 27 values, 101 uses

| Value | Uses | Token(s) | Where (feature: uses) | Role | Contrast on page |
|---|---|---|---|---|---|
| `#C63F3F` | 19 | errorRed | designer/store_setup 7, designer/common 5, designer/profile 4, designer/account 2 …+1 | error / destructive | 4.7 |
| `#B3261E` | 12 | danger | shared/auth 4, shared/reels 3, core 2, designer/auth 1 …+2 | error / destructive | 6.1 |
| `#C8912F` | 12 | brandy | designer/auth 5, designer/store_setup 2, user/discovery 2, shared/auth 1 …+2 | accent | 2.6 |
| `#E20000` | 9 | acctDanger | user/account 9 | error / destructive | 4.6 |
| `#D62839` | 6 | editorDanger | designer/content 6 | error / destructive | 4.6 |
| `#C0392B` | 3 | deleteText | designer/profile 3 | text | 5.0 |
| `#BB4B47` | 3 | deleteRed | designer/account 3 | error / destructive | 4.6 |
| `#C93B3B` | 3 | supportInfoRed | designer/support 3 | error / destructive | 4.7 |
| `#FF3347` | 3 | likeRed | user/feed 2, shared/reels 1 | error / destructive | 3.3 |
| `#D93838` | 3 | portfolioFormStar | designer/portfolio 2, designer/common 1 | error / destructive | 4.3 |
| `#D94A38` | 2 | requiredRed | designer/common 2 | error / destructive | 3.9 |
| `#C59B63` | 2 | goldMuted, twine | designer/store_setup 2 | secondary text | 2.4 |
| `#E53E3E` | 2 | badgeRed | designer/notifications 1, designer/shell 1 | error / destructive | 3.8 |
| `#C53030` | 2 | cancelledText | designer/bookings 2 | text | 5.1 |
| `#C84B31` | 2 | inactiveText | designer/services 2 | text | 4.3 |
| `#D32F2F` | 2 | requiredStar | designer/common 2 | error / destructive | 4.6 |
| `#990000` | 2 | warnTitle | designer/account 2 | text | 8.3 |
| `#E11D48` | 2 | byeHeart, serviceFormStar | designer/account 1, designer/common 1 | error / destructive | 4.4 |
| `#DD1421` | 2 | sheetDanger | designer/content 2 | error / destructive | 4.6 |
| `#E07A1F` | 2 | notifOrange | designer/notifications 2 | category icon | 2.8 |
| `#D9443A` | 2 | notifRed | designer/notifications 2 | error / destructive | 4.0 |
| `#E0352B` | 1 | cinnabar | user/discovery 1 | accent | 4.1 |
| `#FF7900` | 1 | iconOrange | designer/dashboard 1 | category icon | 2.4 |
| `#FF4D6B` | 1 | iconRose | designer/dashboard 1 | like / accent | 3.0 |
| `#EF4444` | 1 | rose | designer/bookings 1 | like / accent | 3.5 |
| `#B46A17` | 1 | copper | user/feed 1 | accent | 3.9 |
| `#A86A10` | 1 | copperChevron | user/portfolio 1 | accent | 4.1 |

### Status / category accents — 20 values, 89 uses

| Value | Uses | Token(s) | Where (feature: uses) | Role | Contrast on page |
|---|---|---|---|---|---|
| `#8A6420` | 31 | goldText | user/discovery 6, designer/auth 5, user/auth 4, user/feed 3 …+7 | text | 5.0 |
| `#627185` | 25 | acctMuted | user/account 25 | secondary text | 4.6 |
| `#617187` | 6 | settingsMuted | designer/account 6 | secondary text | 4.6 |
| `#637184` | 5 | supportMuted | designer/support 5 | secondary text | 4.6 |
| `#4A5568` | 4 | supportBody | designer/support 4 | text | 7.0 |
| `#94651C` | 3 | rope | user/discovery 3 | accent | 4.7 |
| `#F5DFAD` | 2 | goldLight | core 1, shared/auth 1 | accent | 1.2 |
| `#2B6CB0` | 2 | upcomingText | designer/bookings 2 | text | 5.0 |
| `#7B55D9` | 2 | notifViolet | designer/notifications 2 | category icon | 4.7 |
| `#E6CF9C` | 1 | zombie | designer/auth 1 | accent | 1.4 |
| `#7B4B2E` | 1 | panelBanner | designer/dashboard 1 | background / fill | 6.7 |
| `#A05CFF` | 1 | iconViolet | designer/dashboard 1 | category icon | 3.6 |
| `#3B82F6` | 1 | blue | designer/bookings 1 | category icon | 3.4 |
| `#4F46E5` | 1 | indigo | designer/bookings 1 | category icon | 5.8 |
| `#8B5CF6` | 1 | purple | designer/bookings 1 | category icon | 3.9 |
| `#5826AE` | 1 | requestText | designer/bookings 1 | text | 8.5 |
| `#43475A` | 1 | portfolioSubtitle | user/portfolio 1 | text | 8.5 |
| `#2F6FDB` | 1 | notifBlue | designer/notifications 1 | category icon | 4.4 |
| `#A47E3B` | 0 | gold | unused | accent | 3.5 |
| `#D1AF84` | 0 | goldSoft | unused | accent | 1.9 |

### Borders & dividers — 25 values, 56 uses

| Value | Uses | Token(s) | Where (feature: uses) | Role | Contrast on page |
|---|---|---|---|---|---|
| `#E3DED2` | 13 | satinLinen | user/designer_profile 6, designer/store_setup 2, user/booking_flow 2, user/discovery 2 …+1 | border / divider | 1.2 |
| `#CFDCD3` | 6 | availButtonLine | designer/availability 6 | border / divider | 1.3 |
| `#DCE3DF` | 4 | borderMoss | designer/store_setup 3, designer/common 1 | border / divider | 1.2 |
| `#CDDDD5` | 4 | portfolioFormLine | designer/portfolio 3, designer/common 1 | border / divider | 1.3 |
| `#E2D8BF` | 3 | boneDark | shared/auth 2, designer/auth 1 | border / divider | 1.3 |
| `#E2DDD5` | 3 | editLine | designer/profile 2, designer/common 1 | border / divider | 1.3 |
| `#E7DDC8` | 2 | bone | shared/auth 2 | border / divider | 1.3 |
| `#C3CEC9` | 2 | dropzoneBorder | designer/store_setup 2 | background / fill | 1.5 |
| `#DDD7CE` | 2 | sandBorder | designer/store_setup 2 | border / divider | 1.3 |
| `#CBD5E0` | 2 | uploadDash | designer/services 2 | border / divider | 1.4 |
| `#D1E7DC` | 1 | successBg | user/auth 1 | background / fill | 1.2 |
| `#E6E2D8` | 1 | borderWarm | user/discovery 1 | border / divider | 1.2 |
| `#E6E0D8` | 1 | borderTag | user/discovery 1 | border / divider | 1.2 |
| `#E7DCC0` | 1 | blobSand | shared/auth 1 | background / fill | 1.3 |
| `#E5E1DB` | 1 | fieldBorderWarm | designer/common 1 | border / divider | 1.2 |
| `#CFC9BB` | 1 | foggyGray | user/discovery 1 | secondary text | 1.5 |
| `#D5E5DF` | 1 | summaryLine | designer/bookings 1 | border / divider | 1.2 |
| `#B2B9B5` | 1 | toggleOff | designer/services 1 | border / divider | 1.9 |
| `#F9D6D5` | 1 | deleteLine | designer/profile 1 | border / divider | 1.2 |
| `#CBD5E1` | 1 | switchOff | designer/account 1 | border / divider | 1.4 |
| `#D3DFDC` | 1 | passwordLine | designer/common 1 | border / divider | 1.3 |
| `#D9D3C6` | 1 | sisal | user/designer_profile 1 | border / divider | 1.4 |
| `#E7E2D6` | 1 | pampasBorder | user/designer_profile 1 | border / divider | 1.2 |
| `#DCD6C8` | 1 | moonMist | user/designer_profile 1 | border / divider | 1.3 |
| `#B7BCBA` | 1 | sheetHandle | designer/content 1 | border / divider | 1.8 |

### Light neutrals (backgrounds / fills) — 150 values, 415 uses

| Value | Uses | Token(s) | Where (feature: uses) | Role | Contrast on page |
|---|---|---|---|---|---|
| `#F9F7F3` | 64 | paper | designer/availability 21, user/designer_profile 12, shared/auth 6, designer/store_setup 6 …+7 | background / fill | 1.0 |
| `#FAF9F6` | 16 | panelBg, portfolioPageBg | designer/portfolio 4, designer/account 3, designer/bookings 3, designer/dashboard 2 …+4 | background / fill | 1.0 |
| `#F9F6F1` | 12 | pageBg, creamSoft | user/discovery 6, user/auth 1, core 1, user/bookings 1 …+3 | background / fill | 1.0 |
| `#FAF8F5` | 12 | editBg, chipBg | designer/store_setup 4, designer/account 3, designer/profile 2, designer/support 2 …+1 | background / fill | 1.0 |
| `#EBF1EE` | 11 | chipMoss | designer/store_setup 11 | background / fill | 1.1 |
| `#FCFAF6` | 11 | acctBg | user/account 11 | background / fill | 1.0 |
| `#FAF8F3` | 10 | creamWarm, calBg | user/auth 7, designer/availability 3 | background / fill | 1.0 |
| `#F8F6F0` | 9 | cream | core 4, user/auth 2, shared/auth 1, designer/auth 1 …+1 | background / fill | 1.0 |
| `#F8F6F1` | 9 | springWood | user/designer_profile 3, designer/content 2, user/booking_flow 2, user/discovery 2 | background / fill | 1.0 |
| `#EEECE7` | 9 | acctLine | user/account 9 | border / divider | 1.1 |
| `#FBFAF7` | 8 | cardBg | user/discovery 4, user/designer_profile 3, user/booking_flow 1 | background / fill | 1.0 |
| `#E3EBE5` | 8 | availLine, mintHalo | designer/availability 6, user/booking_flow 1, user/designer_profile 1 | background / fill | 1.1 |
| `#EDF2EB` | 7 | acctTint | user/account 7 | background / fill | 1.1 |
| `#E5E7EB` | 6 | unavLine, gray200 | designer/availability 5, designer/bookings 1 | border / divider | 1.1 |
| `#E2E8F0` | 6 | supportLine, serviceFormLine | designer/support 3, designer/services 2, designer/common 1 | border / divider | 1.1 |
| `#E5EBE5` | 6 | articleLine | designer/support 6 | border / divider | 1.1 |
| `#FDFCFA` | 6 | vistaWhite | user/booking_flow 6 | background / fill | 1.1 |
| `#EFEBE4` | 6 | calLine | designer/availability 6 | border / divider | 1.1 |
| `#E5E3D8` | 4 | border | shared/auth 4 | border / divider | 1.2 |
| `#EEF4F0` | 4 | mist | designer/store_setup 2, shared/auth 1, designer/auth 1 | background / fill | 1.0 |
| `#E1E6E1` | 4 | stepGrey | designer/store_setup 4 | secondary text | 1.2 |
| `#E8E6E0` | 4 | settingsLine | designer/account 4 | border / divider | 1.2 |
| `#E8F5EE` | 4 | articleTint | designer/support 4 | background / fill | 1.0 |
| `#FCFBF8` | 4 | editorBg, ivory | designer/content 3, user/portfolio 1 | background / fill | 1.0 |
| `#FFFDFC` | 4 | editorField | designer/content 4 | background / fill | 1.1 |
| `#E6E8E8` | 4 | editorBorder | designer/content 4 | border / divider | 1.1 |
| `#EBF5F2` | 4 | portfolioTint | designer/portfolio 4 | background / fill | 1.0 |
| `#E6F4F0` | 4 | unavTint | designer/availability 4 | background / fill | 1.0 |
| `#EAE6DF` | 3 | cardLine, serviceBorder | designer/store_setup 2, user/designer_profile 1 | background / fill | 1.2 |
| `#E9EFE9` | 3 | grayNurse | user/designer_profile 2, user/booking_flow 1 | secondary text | 1.1 |
| `#E1E6E2` | 3 | historyLine | designer/bookings 3 | border / divider | 1.2 |
| `#E1EAE5` | 3 | profileLine | designer/profile 3 | border / divider | 1.1 |
| `#E9E5DE` | 3 | deleteCardLine | designer/account 3 | background / fill | 1.2 |
| `#ECE7DC` | 3 | borderIvory | user/booking_flow 3 | border / divider | 1.1 |
| `#E8ECEA` | 3 | sheetBorder | designer/content 3 | border / divider | 1.1 |
| `#F1F2F1` | 3 | availOffChip | designer/availability 3 | background / fill | 1.0 |
| `#ECE7E2` | 2 | borderCard | user/auth 2 | background / fill | 1.1 |
| `#E3ECE6` | 2 | successCircle | shared/auth 1, user/auth 1 | background / fill | 1.1 |
| `#E6EAE8` | 2 | borderCool | user/bookings 2 | border / divider | 1.1 |
| `#EBEFEA` | 2 | stepIdle | designer/store_setup 2 | background / fill | 1.1 |
| `#E4ECE9` | 2 | stepLine | designer/store_setup 2 | border / divider | 1.1 |
| `#EEF2EE` | 2 | stepLocked, availDivider | designer/auth 1, designer/availability 1 | border / divider | 1.0 |
| `#E8F5E9` | 2 | confirmedBg, verifiedBg | designer/bookings 1, designer/profile 1 | background / fill | 1.0 |
| `#FDF2F2` | 2 | roseBg, warnBg | designer/bookings 1, designer/account 1 | background / fill | 1.0 |
| `#ECFDF5` | 2 | emeraldBg | designer/bookings 2 | background / fill | 1.0 |
| `#E8E7E3` | 2 | servicesLine | designer/services 2 | border / divider | 1.1 |
| `#EDF5F2` | 2 | settingsTint | designer/account 2 | background / fill | 1.0 |
| `#FDE2E2` | 2 | warnIconBg | designer/account 2 | background / fill | 1.1 |
| `#D1F2E5` | 2 | articleTintStrong | designer/support 2 | background / fill | 1.1 |
| `#E6EDE8` | 2 | mintCircle | user/booking_flow 1, user/designer_profile 1 | background / fill | 1.1 |
| `#E8E6E2` | 2 | feedBorder | user/feed 2 | border / divider | 1.2 |
| `#EFEADF` | 2 | whiteRock | user/designer_profile 2 | background / fill | 1.1 |
| `#F7FAFC` | 2 | uploadZone | designer/services 2 | background / fill | 1.0 |
| `#E7F4EC` | 2 | notifGreenBg | designer/notifications 2 | background / fill | 1.1 |
| `#FDF0E3` | 2 | notifOrangeBg | designer/notifications 2 | background / fill | 1.0 |
| `#FCE9E7` | 2 | notifRedBg | designer/notifications 2 | background / fill | 1.1 |
| `#F0EBFC` | 2 | notifVioletBg | designer/notifications 2 | background / fill | 1.1 |
| `#E6EFE9` | 2 | availChip | designer/availability 2 | background / fill | 1.1 |
| `#E9E2D8` | 2 | imagePlaceholder | core 2 | secondary text | 1.2 |
| `#F3EAD8` | 1 | soonBg | core 1 | background / fill | 1.1 |
| `#ECE6DC` | 1 | frameBg | core 1 | background / fill | 1.2 |
| `#EAF0EC` | 1 | stateIconBg | core 1 | background / fill | 1.1 |
| `#FAF4EA` | 1 | creamTint | user/auth 1 | background / fill | 1.0 |
| `#F0EBE4` | 1 | borderBell | core 1 | border / divider | 1.1 |
| `#F2EDE4` | 1 | borderRow | user/discovery 1 | border / divider | 1.1 |
| `#F3EFE7` | 1 | tagFill | user/discovery 1 | background / fill | 1.1 |
| `#E6EEEC` | 1 | navActive | user/shell 1 | background / fill | 1.1 |
| `#F0EFEA` | 1 | chipInactive | user/bookings 1 | background / fill | 1.1 |
| `#E8EDE9` | 1 | promoBg | user/bookings 1 | background / fill | 1.1 |
| `#EAF5F2` | 1 | statusBg | user/bookings 1 | background / fill | 1.0 |
| `#E9F0E9` | 1 | profileBanner | user/profile 1 | background / fill | 1.1 |
| `#FAF5EE` | 1 | metricBg | user/profile 1 | background / fill | 1.0 |
| `#F0EAE1` | 1 | menuBorder | user/profile 1 | border / divider | 1.1 |
| `#DBE6DE` | 1 | blobGreen | shared/auth 1 | background / fill | 1.2 |
| `#E2E5E1` | 1 | borderStone | designer/common 1 | border / divider | 1.2 |
| `#FBF3E2` | 1 | citrine | designer/auth 1 | background / fill | 1.0 |
| `#EEF0E6` | 1 | haze | designer/auth 1 | background / fill | 1.1 |
| `#F7F2EB` | 1 | sandFill | designer/store_setup 1 | background / fill | 1.0 |
| `#F3ECE1` | 1 | merino | user/discovery 1 | background / fill | 1.1 |
| `#F0ECE3` | 1 | pearlBush | user/discovery 1 | background / fill | 1.1 |
| `#F0EEEA` | 1 | panelCardLine | designer/dashboard 1 | background / fill | 1.1 |
| `#F0F6F3` | 1 | tileMint | designer/dashboard 1 | background / fill | 1.0 |
| `#FCF3EB` | 1 | tilePeach | designer/dashboard 1 | background / fill | 1.0 |
| `#F4F0FF` | 1 | tileLavender | designer/dashboard 1 | background / fill | 1.0 |
| `#FFF0F2` | 1 | tileBlush | designer/dashboard 1 | background / fill | 1.0 |
| `#E5F6EE` | 1 | navActiveMint | designer/shell 1 | background / fill | 1.0 |
| `#E6EDE9` | 1 | calendarBtn | designer/bookings 1 | background / fill | 1.1 |
| `#E9F5ED` | 1 | completedBg | designer/bookings 1 | background / fill | 1.0 |
| `#EAF2FC` | 1 | upcomingBg | designer/bookings 1 | background / fill | 1.0 |
| `#FCEBEC` | 1 | cancelledBg | designer/bookings 1 | background / fill | 1.1 |
| `#F4F8F6` | 1 | summaryBg | designer/bookings 1 | background / fill | 1.0 |
| `#F3F4F6` | 1 | gray100 | designer/bookings 1 | secondary text | 1.0 |
| `#E2F0EC` | 1 | returningBg | designer/bookings 1 | background / fill | 1.1 |
| `#EFF6FF` | 1 | blueBg | designer/bookings 1 | background / fill | 1.0 |
| `#EEF2F6` | 1 | indigoBg | designer/bookings 1 | background / fill | 1.0 |
| `#FAF5FF` | 1 | purpleBg | designer/bookings 1 | background / fill | 1.0 |
| `#F9F5FF` | 1 | requestBg | designer/bookings 1 | background / fill | 1.0 |
| `#F0FDFA` | 1 | tealBg | designer/bookings 1 | background / fill | 1.0 |
| `#F1EFEB` | 1 | chipStone | designer/services 1 | background / fill | 1.1 |
| `#E1F2ED` | 1 | activeBg | designer/services 1 | background / fill | 1.1 |
| `#FCECE7` | 1 | inactiveBg | designer/services 1 | background / fill | 1.1 |
| `#EAEAE8` | 1 | draftBg | designer/services 1 | background / fill | 1.1 |
| `#EBF5F0` | 1 | viewBtnBg | designer/services 1 | background / fill | 1.0 |
| `#EBF2EE` | 1 | profileRowIcon | designer/profile 1 | category icon | 1.1 |
| `#FCECEB` | 1 | deleteBg | designer/profile 1 | background / fill | 1.1 |
| `#FFF1F0` | 1 | deleteIconBg | designer/profile 1 | background / fill | 1.0 |
| `#EFECE5` | 1 | editChip | designer/profile 1 | background / fill | 1.1 |
| `#F2F6F4` | 1 | passwordPanel | designer/account 1 | background / fill | 1.0 |
| `#E0ECE8` | 1 | passwordIconBg | designer/account 1 | background / fill | 1.1 |
| `#F4F7F5` | 1 | passwordCheckBg | designer/account 1 | background / fill | 1.0 |
| `#FDE8E8` | 1 | warnLine | designer/account 1 | border / divider | 1.1 |
| `#F4F1EA` | 1 | altPanel | designer/account 1 | background / fill | 1.0 |
| `#E8F1EC` | 1 | altIconBg | designer/account 1 | background / fill | 1.1 |
| `#E1EFEA` | 1 | deletedCircle | designer/account 1 | background / fill | 1.1 |
| `#E2ECE9` | 1 | deletedCloud | designer/account 1 | background / fill | 1.1 |
| `#F0F7F4` | 1 | mailCardBg | designer/account 1 | background / fill | 1.0 |
| `#E5F2F0` | 1 | mailIconBg | designer/account 1 | background / fill | 1.1 |
| `#FAF0F2` | 1 | byeCardBg | designer/account 1 | background / fill | 1.0 |
| `#FCDCE2` | 1 | byeIconBg | designer/account 1 | background / fill | 1.2 |
| `#F1F1F1` | 1 | supportCallCard | designer/support 1 | background / fill | 1.0 |
| `#D1F5EC` | 1 | supportPhoneBg | designer/support 1 | background / fill | 1.1 |
| `#D1EAE0` | 1 | supportNumberLine | designer/support 1 | border / divider | 1.2 |
| `#FFF2F2` | 1 | supportInfoBg | designer/support 1 | background / fill | 1.0 |
| `#FEE2E2` | 1 | supportInfoIconBg | designer/support 1 | background / fill | 1.1 |
| `#F3EFE6` | 1 | sandCard | user/booking_flow 1 | background / fill | 1.1 |
| `#EBE6DB` | 1 | borderSand | user/booking_flow 1 | border / divider | 1.2 |
| `#E9E4D9` | 1 | dividerSand | user/booking_flow 1 | border / divider | 1.2 |
| `#EDEDEB` | 1 | feedDivider | user/feed 1 | border / divider | 1.1 |
| `#F1F4F1` | 1 | tagMint | user/feed 1 | background / fill | 1.0 |
| `#F6F1E8` | 1 | openButton | user/portfolio 1 | background / fill | 1.0 |
| `#F1EEE6` | 1 | searchSand | user/designer_profile 1 | background / fill | 1.1 |
| `#F3F1EA` | 1 | pampas | user/designer_profile 1 | background / fill | 1.0 |
| `#F2F5F7` | 1 | editorChip | designer/content 1 | background / fill | 1.0 |
| `#F0F3F2` | 1 | sheetClose | designer/content 1 | background / fill | 1.0 |
| `#FDE5E7` | 1 | sheetDangerBg | designer/content 1 | background / fill | 1.1 |
| `#E6F0EF` | 1 | toolSelected | designer/content 1 | background / fill | 1.1 |
| `#FAF9F5` | 1 | serviceFormBg | designer/services 1 | background / fill | 1.0 |
| `#E6F2ED` | 1 | publishTint | designer/services 1 | background / fill | 1.1 |
| `#EFEDE7` | 1 | notifDivider | designer/notifications 1 | border / divider | 1.1 |
| `#EDEBE5` | 1 | notifChip | designer/notifications 1 | background / fill | 1.1 |
| `#E7EFFD` | 1 | notifBlueBg | designer/notifications 1 | background / fill | 1.1 |
| `#F6F8F5` | 1 | availBg | designer/availability 1 | background / fill | 1.0 |
| `#F6FAF7` | 1 | availSlotBg | designer/availability 1 | background / fill | 1.0 |
| `#E3E6E3` | 1 | availOffLine | designer/availability 1 | border / divider | 1.2 |
| `#EFF3EC` | 1 | acctMapBg | user/account 1 | background / fill | 1.0 |
| `#F1F3EC` | 1 | acctAllowBg | user/account 1 | background / fill | 1.0 |
| `#FDECE9` | 1 | acctDangerBg | user/account 1 | background / fill | 1.1 |
| `#FCDEDA` | 1 | acctDangerTint | user/account 1 | background / fill | 1.2 |
| `#ECEBE8` | 0 | cararra | unused | background / fill | 1.1 |
| `#E1EBDE` | 0 | acctTintStrong | unused | background / fill | 1.1 |

### Translucent tokens (scrims, shadows, tints) — 8

| Value | Uses | Token | Where |
|---|---|---|---|
| `#FFFFFF @80%` | 5 | reelMuted | shared/reels 4, designer/content 1 |
| `#0C2219 @12%` | 4 | borderSoft | user/auth 3, shared/auth 1 |
| `#000000 @35%` | 2 | reelPill | shared/reels 2 |
| `#FFFFFF @25%` | 2 | reelPillBorder | shared/reels 2 |
| `#000000 @70%` | 1 | reelScrim | shared/reels 1 |
| `#153027 @66%` | 1 | serviceScrim | user/designer_profile 1 |
| `#153027 @55%` | 1 | photoButton | user/designer_profile 1 |
| `#153027 @60%` | 1 | photoCounter | user/designer_profile 1 |

## Appendix B: raw `Color(0x…)` outside the palette file

| Value | Uses | Where |
|---|---|---|
| `#E9E2D8` | 5 | user/bookings/presentation/screens/bookings_screen.dart:436<br>user/designer_profile/presentation/screens/designer_profile_screen.dart:424<br>user/discovery/presentation/screens/search_results_screen.dart:495<br>user/discovery/presentation/screens/user_home_screen.dart:439<br>user/discovery/presentation/screens/user_search_screen.dart:818 |
| `#ECE8E0` | 4 | user/discovery/presentation/widgets/search_filter_sheet.dart:238<br>user/discovery/presentation/widgets/search_filter_sheet.dart:311<br>user/discovery/presentation/widgets/search_filter_sheet.dart:417<br>user/discovery/presentation/widgets/search_filter_sheet.dart:528 |
| `#E9EEE9` | 2 | lib/core/widgets/not_found_screen.dart:41<br>user/discovery/presentation/widgets/search_filter_sheet.dart:537 |
| `#EEF4F0` | 2 | designer/auth/presentation/screens/verification_screen.dart:368<br>designer/auth/presentation/screens/verification_screen.dart:369 |
| `#000000 @25%` | 2 | designer/availability/presentation/widgets/schedule_widgets.dart:140<br>designer/profile/presentation/screens/edit_profile_screen.dart:869 |
| `#16352B @3%` | 2 | user/discovery/presentation/screens/user_search_screen.dart:505<br>user/discovery/presentation/screens/user_search_screen.dart:655 |
| `#F1EFEA` | 2 | user/discovery/presentation/screens/user_search_screen.dart:795<br>user/discovery/presentation/widgets/search_filter_sheet.dart:348 |
| `#000000 @20%` | 2 | user/discovery/presentation/widgets/home_cards.dart:39<br>user/shell/presentation/widgets/user_bottom_nav.dart:226 |
| `#FAF5EB` | 1 | lib/core/widgets/app_logo.dart:28 |
| `#F4F1E6` | 1 | lib/core/widgets/app_logo.dart:33 |
| `#F9F5EF` | 1 | auth/presentation/screens/role_selection_screen.dart:158 |
| `#F8F7EF` | 1 | auth/presentation/screens/welcome_screen.dart:24 |
| `#F5E8E8` | 1 | auth/presentation/screens/welcome_screen.dart:79 |
| `#0A231C` | 1 | auth/presentation/screens/welcome_screen.dart:95 |
| `#EEF0E6 @0%` | 1 | designer/auth/presentation/screens/verification_screen.dart:129 |
| `#EEF4F0 @0%` | 1 | designer/auth/presentation/screens/verification_screen.dart:370 |
| `#513422 @69%` | 1 | designer/dashboard/presentation/screens/designer_dashboard_screen.dart:315 |
| `#5C3B2C @53%` | 1 | designer/dashboard/presentation/screens/designer_dashboard_screen.dart:316 |
| `#201409 @0%` | 1 | designer/dashboard/presentation/screens/designer_dashboard_screen.dart:317 |
| `#2F352C @4%` | 1 | designer/dashboard/presentation/screens/designer_dashboard_screen.dart:559 |
| `#024C43` | 1 | designer/profile/presentation/screens/my_profile_screen.dart:193 |
| `#0A2D27` | 1 | designer/profile/presentation/screens/my_profile_screen.dart:366 |
| `#E1306C` | 1 | designer/profile/presentation/widgets/social_icon.dart:18 |
| `#1877F2` | 1 | designer/profile/presentation/widgets/social_icon.dart:19 |
| `#E60023` | 1 | designer/profile/presentation/widgets/social_icon.dart:20 |
| `#171515` | 1 | designer/profile/presentation/widgets/social_icon.dart:21 |
| `#000000 @8%` | 1 | designer/shell/presentation/widgets/designer_bottom_nav.dart:49 |
| `#FAF9F6` | 1 | designer/store_setup/presentation/widgets/store_setup_widgets.dart:401 |
| `#FAF8F5` | 1 | user/auth/presentation/screens/account_created_screen.dart:304 |
| `#16352B @4%` | 1 | user/discovery/presentation/screens/user_search_screen.dart:404 |
| `#B9B7B2` | 1 | user/discovery/presentation/screens/user_search_screen.dart:462 |
| `#000000 @30%` | 1 | user/discovery/presentation/widgets/home_cards.dart:118 |
| `#D64545` | 1 | user/discovery/presentation/widgets/home_cards.dart:356 |
| `#BDBBB6` | 1 | user/discovery/presentation/widgets/search_filter_sheet.dart:103 |
| `#E7E3DB` | 1 | user/discovery/presentation/widgets/search_filter_sheet.dart:351 |
| `#D9D5CC` | 1 | user/discovery/presentation/widgets/search_filter_sheet.dart:455 |
| `#CFCBC3` | 1 | user/discovery/presentation/widgets/search_filter_sheet.dart:576 |
| `#18332C` | 1 | user/feed/presentation/widgets/feed_post_card.dart:68 |
| `#111111` | 1 | user/feed/presentation/widgets/feed_post_card.dart:291 |
| `#252017` | 1 | user/portfolio/presentation/screens/portfolio_screen.dart:286 |
| `#000000 @15%` | 1 | user/shell/presentation/widgets/user_bottom_nav.dart:209 |

## Appendix C: Material `Colors.*`

| Colour | Uses | Where |
|---|---|---|
| `Colors.white` | 236 | designer/content 23, designer/availability 21, user/discovery 21, shared/reels 18, core 14 |
| `Colors.transparent` | 22 | core 3, shared/auth 3, shared/reels 3, designer/content 2, designer/availability 1 |
| `Colors.black` | 13 | designer/store_setup 6, designer/content 4, core 1, designer/support 1, user/profile 1 |
| `Colors.black26` | 1 | designer/content 1 |
| `Colors.black12` | 1 | designer/portfolio 1 |

## Appendix D: where each old colour went

Each old per-screen token, grouped by the role (or special case) that replaced it. Line tokens became `border`, or `divider` when drawn as a 1 px rule or inside a `Divider`.

| Role | Old tokens |
|---|---|
| `accent` | iconViolet, notifViolet, purple |
| `accentBg` | notifVioletBg, purpleBg, requestBg, tileLavender |
| `accentText` | requestText |
| `background` | acctBg, availBg, availSlotBg, calBg, cardBg, chipBg, cream, creamSoft, creamWarm, editBg, editorBg, gray100, ivory, metricBg, pageBg, panelBg, paper, passwordCheckBg, portfolioPageBg, serviceFormBg, springWood, summaryBg, tileBlush |
| `bannerBrown` | panelBanner |
| `border` | acctLine (`divider` inside Divider widgets), articleLine (`divider` inside Divider widgets), authBorder, availButtonLine, availLine, availOffLine, blobSand, bone, boneDark, borderBell, borderCard, borderCool, borderIvory, borderMoss, borderRow, borderSand, borderSoft, borderStone, borderTag, borderWarm, calLine (`divider` inside Divider widgets), cardLine, deleteCardLine, deleteLine, editLine, editorBorder, feedBorder, fieldBorderWarm, historyLine, menuBorder, pampasBorder, panelCardLine, passwordLine, portfolioFormLine, profileLine, sandBorder, satinLinen (`divider` inside Divider widgets), serviceBorder, serviceFormLine, servicesLine, settingsLine (`divider` inside Divider widgets), sheetBorder, stepLine, summaryLine, supportLine, supportNumberLine, unavLine, warnLine |
| `borderStrong` | dropzoneBorder, sheetHandle, switchOff, toggleOff, uploadDash |
| `divider` | availDivider, dividerSand, feedDivider, notifDivider |
| `error` | acctDanger, badgeRed, byeHeart, cancelledText, danger, deleteRed, deleteText, editorDanger, errorRed, inactiveText, notifRed, portfolioFormStar, requiredRed, requiredStar, rose, serviceFormStar, sheetDanger, supportInfoRed, warnTitle |
| `errorBg` | acctDangerBg, byeCardBg, cancelledBg, deleteBg, inactiveBg, notifRedBg, roseBg, sheetDangerBg, supportInfoBg, warnBg |
| `imagePlaceholder` | foggyGray, moonMist, sisal |
| `info` | blue, indigo, notifBlue, upcomingText |
| `infoBg` | blueBg, indigoBg, notifBlueBg, upcomingBg |
| `like` | cinnabar, iconRose, likeRed |
| `mediaBackground` | reelBackground |
| `onScrimLine` | reelPillBorder |
| `onScrimMuted` | reelMuted |
| `photoScrim` | photoButton, photoCounter, serviceScrim |
| `primary` | acctGreen, acctSave, acctSection, articleGreen, articleInk, bush, calGreen, chipTeal, como, deepFir, deleteInk, deletedGreen, detailsGreen, editGreen, editorInk, emeraldDeep, forestDeep, galleryInk, greenInk, historyGreen, navLabelActive, notifInk, panelTeal, passwordGreen, pine, pineDeep, pineInk, portfolioInk, portfolioTeal, profileHeader, profileInk, serviceFormTitle, servicesGreen, settingsGreen, supportInk, tagTeal, tealDeep, unavGreen |
| `primaryDark` | forest |
| `primaryLight` | acctMapBg, acctTint, acctTintStrong, altIconBg, articleTint, articleTintStrong, availChip, blobGreen, calendarBtn, chipMoss, deletedCloud, grayNurse, mailCardBg, mintCircle, mintHalo, mist, navActive, navActiveMint, passwordPanel, portfolioTint, profileBanner, profileRowIcon, promoBg, publishTint, settingsTint, stateIconBg, stepGrey, stepIdle, stepLocked, supportPhoneBg, tagMint, tileMint, toolSelected, unavTint, viewBtnBg |
| `scrim` | reelPill |
| `scrimStrong` | reelScrim |
| `secondary` | copperChevron, goldText, rope |
| `secondaryFill` | brandy, diSerria, gold, goldBright, goldDark, goldLabel, goldMuted, goldSoft, twine |
| `secondaryLight` | goldLight, zombie |
| `success` | activeText, calBooked, completedText, confirmedText, deletedBadge, emerald, notifGreen, oceanGreen, returningText, statusText, successText, teal, verifiedText |
| `successBg` | activeBg, authSuccessBg, completedBg, confirmedBg, deletedCircle, emeraldBg, notifGreenBg, returningBg, statusBg, successCircle, tealBg, verifiedBg |
| `surface` | acctDangerTint (icon circle on a tinted card), byeIconBg (icon circle on a tinted card), deleteIconBg (icon circle on a tinted card), editorField, mailIconBg (icon circle on a tinted card), passwordIconBg (icon circle on a tinted card), supportInfoIconBg (icon circle on a tinted card), vistaWhite, warnIconBg (icon circle on a tinted card) |
| `surfaceVariant` | acctAllowBg, altPanel, availOffChip, cararra, chipInactive, chipStone, creamTint, draftBg, editChip, editorChip (not info), frameBg, gray200, haze, merino, notifChip, openButton, pampas, pearlBush, sandCard, sandFill, searchSand, sheetClose, soonBg, supportCallCard, tagFill, uploadZone (not info), whiteRock |
| `textBody` | acctBody, articleBody, chipStoneText, fuscous, portfolioSubtitle, supportBody, tagText, tagTextStrong |
| `textDisabled` | availOff, calBlocked, calFaint, dashedMoss, stepGreyText, unavFaint |
| `textHint` | feedHint, lemon, mutedWarm, placeholderSage, taupe |
| `textPrimary` | acctInk, calInk, charcoal, editInk, feedInk, heavyMetal, historyInk, ink, inkDeep, inkMoss, inkSoft, mineShaft, panelNavy, passwordInk, portfolioFormInk, profileRowInk, serviceFormInk, servicesInk, settingsInk, sheetInk, supportDark, textStrong, unavInk |
| `textSecondary` | acctMuted, articleMuted, availMuted, availSlotLabel, boulder, calMuted, corduroy, deleteMuted, deletedMuted, deletedSoft, dove, editMuted, editorMuted, eyebrow, feedMuted, flint, galleryCount, graySage, grey70, historyMuted, ironside, metaText, mutedGreen, mutedGrey, mutedMoss, mutedSage, mutedStone, navLabel, notifMuted, notifTime, panelMuted, passwordMuted, photoCount, portfolioFormMuted, portfolioToggleSub, profileText, serviceFormMuted, servicesMuted, settingsMuted, sheetBackdrop, sheetMuted, slate, stormDust, supportMuted, textMuted, unavMuted |
| `warning` | copper, iconOrange, notifOrange |
| `warningBg` | citrine, notifOrangeBg, tilePeach |
