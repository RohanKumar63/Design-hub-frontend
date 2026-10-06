# PRD.md — Flutter Frontend (Fashion Designer Discovery + Reels)

> **Audience:** Claude Code and the frontend team.
> **Scope:** Flutter UI only — screens, navigation, state, widgets, video player, and local mock data.
> **Out of scope:** Anything server-side. Do not write server code, database code, or API endpoint logic.
> **Data rule:** All screens read data through repository interfaces. In this project, those repositories return **local mock data** (JSON files or Dart fixtures) with fake network delays. Real data sources will be plugged in later by replacing the mock implementations — no screen code should change when that happens.

---

## 1. Product Summary

A fashion app where **customers** discover nearby designers, browse outfits, watch short vertical videos (**Reels**), save favorites, and request appointments. **Designers** manage their profile, catalog, and Reels, and see their analytics and promotions. **Admins** review designers, moderate content, and view dashboards.

### What the UI must achieve
1. Fast, smooth discovery and Reels swiping (keeps users in the app).
2. A visual showcase for designers (Reels + catalog).
3. Clear "Book appointment" / "View outfit" / "Visit designer" actions everywhere.
4. Visible trust signals: verified badges, report buttons, "Sponsored" labels.

---

## 2. Platforms & Apps

| Area | Platform | Layout |
|---|---|---|
| Customer app | Android, iOS | Mobile-first, full-screen Reels |
| Designer panel | Mobile + Flutter Web | Responsive |
| Admin panel | Flutter Web | Desktop-first (tables, queues, dashboards) |

One Flutter codebase with role-based routing. (The source document mentioned Tailwind CSS — it does not apply to Flutter; use a Flutter theme/design-token system instead.)

---

## 3. Tech Stack

| Concern | Package |
|---|---|
| State management | `flutter_riverpod` (+ `riverpod_annotation`) |
| Routing | `go_router` (role guards, deep links) |
| Models | `freezed` + `json_serializable` |
| Video playback | `video_player` wrapped in a `ReelPlayerController` abstraction |
| Visibility | `visibility_detector` |
| Media picking | `image_picker`, `file_picker`, `video_thumbnail` |
| Images | `cached_network_image` |
| Local storage | `shared_preferences` / `hive` (settings, mute preference, recent searches) |
| Location | `geolocator` + `permission_handler` |
| External actions | `url_launcher` (Google Maps, `tel:`, WhatsApp `https://wa.me/`) |
| Sharing | `share_plus` |
| Deep links | `go_router` + `app_links` |
| Charts | `fl_chart` |
| Localization | `flutter_localizations` + ARB files |
| Testing | `flutter_test`, `mocktail`, golden tests, `integration_test` |
| Lint | `very_good_analysis` or `flutter_lints` |

---

## 4. Project Structure (Feature-First)

```
lib/
  main.dart
  app/
    app.dart                 # MaterialApp.router
    router/                  # routes, guards, route names
    theme/                   # colors, typography, spacing, radii
  core/
    widgets/                 # shared UI components (Section 12)
    utils/                   # formatters, validators, extensions
    location/                # permission + city selection
    mock/                    # fixtures (JSON), fake delay helper
  features/
    auth/
    discovery/
    designer_profile/
    catalog/
    reels/
    favorites/
    appointments/
    reviews/
    notifications/
    designer_panel/
    admin_panel/
  each feature/
    data/                    # mock repository implementation, fixtures loader
    domain/                  # entities (freezed), repository interface
    presentation/            # screens, widgets, providers
```

**Rule:** every repository = abstract interface in `domain/` + `Mock…Repository` in `data/`. Mocks simulate delay (300–800 ms), empty results, and errors (toggle via a debug setting) so every UI state can be tested.

---

## 5. Roles & Navigation Guards

| Role | What they can do in the UI |
|---|---|
| Guest | Browse designers and Reels; any action (like, save, book) opens login prompt |
| Customer | Discover, search/filter, watch Reels, like, save, share, follow, contact, book, report |
| Designer | Verification forms, profile/catalog editing, Reels upload & management, inquiries, analytics, promotions |
| Admin | Verification queue, moderation queue, reports, promotions, curated collections, dashboard |

**Guards (`go_router` redirect):**
- Not logged in + protected route → login, then return to original route.
- Wrong role → that role's home.
- Designer not verified → Reels upload & promotions show a "Complete verification" screen.
- Suspended account → blocked screen.

Login state and role come from a mock auth provider (with a debug role switcher for development).

---

## 6. Screens & Flows

### 6.1 Auth & Onboarding
- Splash → route by role.
- Login / Sign up (phone OTP screen + email option — UI only).
- Role selection at sign-up (Customer / Designer).
- Location permission explainer → system prompt → fallback manual city picker.
- Optional style/category preference picker.
- Consent toggles: notifications, analytics, location.

### 6.2 Customer Bottom Navigation
**Home** · **Reels** · **Search** · **Saved** · **Profile**

### 6.3 Discovery (Home)
- Current city chip (tap to change).
- Designer list, sort: distance / rating / relevance / promoted.
- Filter bottom sheet: price band, category, occasion, fabric, style.
- Designer card: image, name, verified badge, rating, distance, price range, favorite heart, "Sponsored" badge if promoted.
- States: skeleton loading, empty ("No designers nearby — change location"), error + retry.

### 6.4 Search
- Search bar with recent searches (stored locally), results for designers and outfits, same filters as Discovery.

### 6.5 Designer Profile
- Header: gallery/cover, name, verified badge, rating, Follow, Favorite.
- Info: specialties, price range, address, working hours (Open/Closed now), description.
- Tabs: **Catalog | Reels | Reviews**.
- Actions: Book appointment, Call, WhatsApp, Directions (Google Maps URL), Share, Report.
- Show a one-time "You're leaving the app" notice before Call/WhatsApp/Maps.

### 6.6 Outfit Detail
- Image gallery, title, description, price range, category, occasion, fabric, style.
- Related Reels strip.
- Actions: Save, Share, Book appointment (pre-filled outfit), Visit designer.

### 6.7 Reels Feed ⭐ (core feature)

**Entry points:** Reels tab, designer profile Reels tab, outfit related Reels, saved Reels, deep link.

**Player behavior:**
- Full-screen vertical `PageView`, one Reel per page, black background, 9:16 (fit other ratios with letterbox).
- Autoplay only when the Reel is ≥ ~70% visible / page settled.
- Pause when swiped away; pause when app goes to background or another screen opens; resume on return.
- **Controller pool:** max 3 alive (previous, current, next). Preload next, dispose the rest.
- Loop on completion; tap = pause/resume; mute toggle (remember choice locally).
- Loading: thumbnail placeholder + spinner. Error: message + Retry.
- Infinite scroll: load the next batch when the user is 2–3 Reels from the end. Show a small loader at the end; "You're all caught up" when no more.
- For mock data, use a handful of public sample vertical videos (HLS or MP4) listed in one fixtures file.

**Overlay:**
- Bottom-left: designer avatar + name (→ profile), verified badge, Follow button, expandable caption, tags.
- **"Sponsored" label** whenever the Reel is promoted — always visible, never hidden.
- Right rail: Like (count), Comment (count, behind feature flag), Save, Share, More (Report).
- Primary CTA: **"View outfit"** if an outfit is linked, otherwise **"Visit designer"**.
- CTA targets: outfit detail, designer profile, appointment form, or WhatsApp.
- Gradient scrim behind text for readability.

**Interactions:**
- Like / double-tap like (heart animation), Save, Follow → instant UI change (optimistic), revert with snackbar if the mock repository returns an error.
- Share → share sheet with link `https://<domain>/reels/{id}` (domain from config).
- Report → bottom sheet with reasons → "Thanks, we'll review it."
- Guest tapping any action → login prompt → back to the same Reel.

### 6.8 Comments (feature flag, Phase 3)
- Bottom sheet, threaded replies, add comment, report comment, "Under review" label on own pending comments.

### 6.9 Appointments
- Form: designer (pre-filled), outfit (optional, pre-filled), date & time picker, notes.
- When opened from a Reel, carry `reelId` and `outfitId` through the route and include them in the submitted appointment object.
- My Appointments list with status chips: Requested, Confirmed, Rescheduled, Cancelled, Completed.

### 6.10 Saved
- Tabs: Designers | Outfits | Reels | Following.
- Saved Reel tap → Reels player starting at that Reel.

### 6.11 Notifications
- List screen with item types (appointment update, new Reel from followed designer, moderation result). Tap → deep link route.

### 6.12 Profile & Settings
- Edit name/avatar/city, consent toggles, language, help, logout.

---

### 6.13 Designer Panel

**Navigation:** Dashboard · Catalog · Reels · Inquiries · Promotions · Profile

**Verification (multi-step form)**
1. Business details  2. KYC document upload  3. Business proof  4. Portfolio images  5. Address (map pin)  6. Contact & working hours  7. Review & submit
- Status screen: Not submitted / Pending / Verified / Rejected (with reason + Resubmit).

**Profile & Catalog**
- Edit profile, gallery, hours, specialties, price range.
- Outfit list + create/edit form (title, description, price min/max, category, occasion, fabric, style, images, active/hidden).

**Reels Management**
- Tabs: **Draft | Processing | Published | Rejected | Archived** (Failed shown as a red badge).
- **Upload flow (UI):**
  1. Pick video (gallery/camera).
  2. Validate on device: format, size, duration, resolution, aspect ratio. Limits live in one config file (placeholder: 60 s, 100 MB, mp4/mov, 9:16 preferred). Show friendly error messages.
  3. Preview player.
  4. Caption + tags (outfit/category/occasion).
  5. Thumbnail: pick a frame from a scrubber or upload an image.
  6. Link to **one**: outfit, collection, or designer profile.
  7. Show prohibited-content rules + confirm checkbox.
  8. Upload screen: progress bar, cancel, retry (mock repository simulates progress).
  9. Reel moves to **Processing** tab → mock flips status to Published/Rejected/Failed after a delay.
- Per-Reel actions: edit caption/tags, hide/unhide, archive, resubmit. Rejected shows reason.

**Inquiries & Appointments**
- List with status filter; Accept / Reschedule / Decline buttons; quick Call/WhatsApp.

**Analytics**
- Date range picker.
- KPI cards: plays, watch time, engagement (likes/saves/shares/comments), profile visits, inquiries.
- Line chart over time + per-Reel table.

**Promotions**
- Flow: choose Reel → package → duration → target location → **expected reach disclaimer** (must be shown) → payment step placeholder → submit.
- Campaign list with payment status and campaign status chips (Pending, Scheduled, Active, Paused, Completed, Rejected).

---

### 6.14 Admin Panel (Web)

**Side navigation:** Dashboard · Verification · Moderation · Reports · Promotions · Collections · Billing · Settings

- **Dashboard:** KPI cards (users, verified designers, published Reels, open reports, watch time, engagement, conversions) + city-wise growth chart + date filter.
- **Verification queue:** table → detail drawer with documents/images → Approve / Reject (reason required) / Request changes.
- **Moderation queue:** tabs for Reels (inline player), reviews, comments, accounts → **Approve, Reject, Hide, Restore**.
- **Reports:** table filtered by type/reason/status → open target → resolve with note.
- **Prohibited-content rules:** editable list (shown to designers during upload).
- **Promotions:** approve/reject, schedule (date pickers), placement select, status/spend view, sponsored toggle.
- **Curated collections:** create/edit, add Reels/outfits, reorder by drag-and-drop.
- **Billing:** read-only table.

Tables: pagination, search, filters, column sorting, bulk select where useful.

---

## 7. UI Data Models (freezed)

These describe what screens need to render. Mock fixtures must match them.

```dart
Reel {
  String id; String caption; List<String> tags;
  String videoUrl; String thumbnailUrl; int durationMs;
  ReelStatus status;          // draft, processing, published, rejected, failed, archived
  bool isHidden; bool isPromoted;
  int likeCount; int saveCount; int commentCount; int shareCount;
  bool isLiked; bool isSaved;
  DesignerSummary designer;   // id, businessName, avatarUrl, isVerified, isFollowing
  OutfitSummary? outfit;      // id, title, priceMin, priceMax, imageUrl
  String? rejectionReason;
  DateTime? publishedAt;
}

Designer { id, businessName, description, address, latitude, longitude, hours,
           verificationStatus, rating, reviewCount, priceMin, priceMax,
           specialties, galleryUrls, distanceKm, isPromoted, isFollowing, isFavorite }

Outfit { id, designerId, title, description, priceMin, priceMax, category,
         occasion, fabric, style, imageUrls, isActive, isSaved }

Review { id, userName, avatarUrl, rating, text, createdAt }

Appointment { id, designer, outfit?, reelId?, requestedSlot, status, notes }

Promotion { id, reel, package, startAt, endAt, targetLocation, amount,
            paymentStatus, campaignStatus }

Page<T> { List<T> items; String? nextCursor; }  // null = end of list
```

Centralize all enums (statuses, categories, occasions, fabrics, styles, report reasons) in one file.

---

## 8. Interaction Tracking (UI side)

Create a `ReelTracker` service in the app that records these moments, stored in memory for now and printed in debug logs. It will be connected to a real destination later without changing screens.

| Moment | Trigger |
|---|---|
| impression | Reel becomes active |
| play_start | Reel active ≥ 1 s and playing (ignore rapid swipes) |
| watch_end | Leaving Reel — record watched ms + completed flag |
| cta_click | CTA tapped (outfit / designer / appointment / contact) |
| share, profile_visit, outfit_open, contact_click | Respective actions from a Reel |
| appointment_created | Appointment submitted with a `reelId` |

Pass `reelId` through navigation (Reel → outfit → appointment) so the final appointment knows which Reel it came from. Respect the analytics consent toggle.

---

## 9. Performance

- Smooth 60 fps swiping on mid-range Android.
- Max 3 video controllers alive; dispose aggressively.
- Scope providers per Reel id so liking one Reel doesn't rebuild the feed.
- Cache images; show last loaded feed/designers instantly on reopen (local cache), then refresh.
- Use `const` widgets and `ListView.builder` / `PageView.builder` everywhere.

---

## 10. Privacy & Trust (UI duties)

- Explain before asking for location; always allow manual city.
- "Sponsored" label on every promoted Reel/designer — non-negotiable.
- Report actions on Reels, comments, reviews, profiles; Block on profiles.
- "Leaving the app" notice before Call/WhatsApp/Maps.
- Consent screens for notifications, analytics, location.
- Debounce like/save/follow buttons.
- No personal data in logs.

---

## 11. Deep Links (routes)

| Path | Screen |
|---|---|
| `/reels/:id` | Reels player at that Reel |
| `/designers/:id` | Designer profile |
| `/outfits/:id` | Outfit detail |
| `/appointments/:id` | Appointment detail (login required) |

---

## 12. Design System

- Tokens in `app/theme/`: colors, typography, spacing (4/8/12/16/24/32), radii, elevation.
- Light theme for app; dark theme forced on Reels.
- Shared widgets: `PrimaryButton`, `SecondaryButton`, `SponsoredBadge`, `VerifiedBadge`, `RatingStars`, `PriceRangeText`, `StatusChip`, `EmptyState`, `ErrorState`, `SkeletonLoader`, `AppBottomSheet`, `ConfirmDialog`, `FilterSheet`, `KpiCard`, `AdminDataTable`.
- Breakpoints: mobile < 600, tablet 600–1024, desktop > 1024.
- Accessibility: semantic labels on icon buttons, 48 dp tap targets, contrast on video overlays, text scaling support.
- All strings in ARB files.

---

## 13. Delivery Phases (Frontend)

| Phase | Scope |
|---|---|
| **1. Foundation** | Project setup, theme, shared widgets, router + guards, auth & onboarding UI, discovery, search/filter, designer profile, outfit detail, reviews, booking form, designer verification forms, admin verification queue. |
| **2. Reels MVP** | Reels feed + player pool, overlay, like/save/share, CTA navigation, designer upload flow, Reels management tabs, admin moderation queue. |
| **3. Engagement** | Follows, notifications screen, interaction tracker, designer analytics dashboard, report flows, deep links, comments (feature flag). |
| **4. Revenue** | Promotion request flow, payment step UI, sponsored labels everywhere, campaign screens (designer + admin), billing table. |

---

## 14. Acceptance Criteria (Frontend)

- [ ] Verified designer can complete the upload flow and see the Reel in Processing, then Published/Rejected/Failed.
- [ ] Unverified designer sees "Complete verification" instead of upload.
- [ ] Customer can swipe through Reels; only the visible one plays.
- [ ] Off-screen Reels pause and controllers are disposed (max 3 alive).
- [ ] CTA opens the linked outfit or designer profile.
- [ ] Like, save, follow, share work with instant feedback; guests get a login prompt.
- [ ] Appointment opened from a Reel includes `reelId`/`outfitId`.
- [ ] Admin can Approve, Reject, Hide, Restore Reels.
- [ ] Designer analytics show plays, watch time, engagement, profile visits, inquiries.
- [ ] Sponsored label shows on all promoted items; promotion status visible in designer and admin screens.
- [ ] Feed loads more before reaching the end.
- [ ] Every screen has loading, empty, and error states.
- [ ] Layouts work on mobile, tablet, and desktop widths.

---

## 15. Open Questions (with current UI assumptions)

| # | Question | Assumption |
|---|---|---|
| 1 | Reels for verified designers only? | Yes (guard is configurable) |
| 2 | Video limits? | 60 s, 100 MB, mp4/mov — in config |
| 3 | Promotion model? | Fixed packages |
| 4 | Payment in v1? | Placeholder step only |
| 5 | Comments in scope? | Phase 3, feature flag |
| 6 | Guests can browse? | Yes, read-only |
| 7 | One app or separate builds? | One codebase, role routing |
| 8 | Login method? | Phone OTP + email screens |
| 9 | Deep link domain? | Placeholder in config |

---

## 16. Instructions for Claude Code

1. Build **only Flutter frontend code**. No server, database, or endpoint code.
2. Follow Section 3 (stack) and Section 4 (structure).
3. For every feature: freezed entity → repository interface → mock repository with fixtures → Riverpod providers → screens.
4. Mock repositories must support success, empty, error, and delay so all UI states are visible.
5. Reels player logic lives only in `features/reels/presentation/player/` with the controller pool; screens never create `VideoPlayerController` directly.
6. Never hide the Sponsored label when `isPromoted` is true.
7. Keep limits, enums, and config values in single files.
8. Write widget tests for: Reel overlay (sponsored label, CTA choice), feed load-more trigger, upload validation, route guards.
9. Where something is unclear, use the assumption in Section 15 and add a `// TODO(confirm):` comment.
