# App Store Review Readiness Audit & Fixes (`Flaunze`)

This document records the App Store review audit findings and the fixes applied across the codebase.

---

## Summary of Issues Found & Fixed

| # | Severity | Issue | What Was Wrong | Fix Applied | Files Changed |
|---|---|---|---|---|---|
| 1 | **Critical** | Account Deletion was mocked in production (Guideline 5.1.1(v), 2.1) | `ApiUserAccountRepository` did not override `deleteAccount()`, and `Services.api()` did not wire an API repository for designer `accountSettings`, causing production Delete Account flows to only clear local mock state without calling the backend. | Added `body` support to `ApiClient.delete`, implemented `deleteAccount` in `ApiUserAccountRepository` (`DELETE /api/profile` with `/api/me` fallback), created `ApiAccountSettingsRepository` (`DELETE /api/designer/account` with `/api/me` fallback), and wired it into `Services.api()`. | `lib/core/network/api_client.dart`, `lib/features/user/account/data/api_user_account_repository.dart`, `lib/features/designer/account/data/api_account_settings_repository.dart`, `lib/app/di/services.dart`, `lib/features/designer/account/presentation/screens/delete_account_screen.dart` |
| 2 | **Critical** | "Coming soon" placeholder labels & toasts (Guideline 2.1) | `all_styles_screen.dart` displayed `'Coming soon'` when a category had 0 designers, and `designer_profile_screen.dart` showed `'$what coming soon'` toasts. | Replaced `'Coming soon'` with `'No designers yet'` and `'$what coming soon'` with `'$what is not available yet'`. | `lib/features/user/discovery/presentation/screens/all_styles_screen.dart`, `lib/features/user/designer_profile/presentation/screens/designer_profile_screen.dart` |
| 3 | **Warning** | Unused `NSContactsUsageDescription` in `Info.plist` (Guideline 5.1.1(ii), 2.3) | `Info.plist` declared Contacts permission even though no feature or package accesses Contacts. | Removed `NSContactsUsageDescription` from `Info.plist`. | `ios/Runner/Info.plist` |
| 4 | **Warning** | Inaccurate `NSCameraUsageDescription` string (Guideline 5.1.1(ii), 2.3) | `NSCameraUsageDescription` claimed the camera is used to take photos for profile/posts, whereas `MediaPicker` only uses `ImageSource.gallery` and the camera is only used for coupon QR scanning. | Updated `NSCameraUsageDescription` to `"Flaunze uses the camera to scan customer coupon QR codes at your store."`. | `ios/Runner/Info.plist` |
| 5 | **Warning** | Unhandled `PlatformException` on Photo Library denial & missing Settings shortcut in QR scanner (Guideline 2.1, 5.1.1) | `GalleryMediaPicker` and its callers did not catch `PlatformException` if photo access was denied/restricted. `QrScanScreen` had no direct *Open Settings* button when camera permission was denied. | Added `MediaPickerException` handling in `GalleryMediaPicker` and all 6 unguarded UI callers (`post_editor_screen.dart`, `reel_editor_screen.dart`, `edit_profile_screen.dart`, `user_edit_profile_screen.dart`, `portfolio_dialogs.dart`, `service_form_screen.dart`). Added an **Open Settings** button (`Geolocator.openAppSettings`) to `QrScanScreen._CameraError`. | `lib/core/media/media_picker.dart`, `lib/features/designer/coupons/presentation/screens/redeem_coupon_screens.dart`, and the 6 media picker callers |
| 6 | **Warning** | Missing iOS Privacy Manifest (`PrivacyInfo.xcprivacy`) | `ios/Runner/` lacked a `PrivacyInfo.xcprivacy` file declaring `NSPrivacyTracking = false` and Required Reason APIs (`UserDefaults`, `FileTimestamp`, `DiskSpace`, `SystemBootTime`). | Created `ios/Runner/PrivacyInfo.xcprivacy` and registered it in `Runner.xcodeproj/project.pbxproj`. | `ios/Runner/PrivacyInfo.xcprivacy`, `ios/Runner.xcodeproj/project.pbxproj` |
| 7 | **Warning** | Unconditional `ngrok-skip-browser-warning` header in release builds (Guideline 2.1, 2.3) | `ApiClient` and `AppImage` sent `ngrok-skip-browser-warning: true` on every API/media request, even when not using an ngrok tunnel. | Guarded the header so it is only sent when `baseUrl.contains('ngrok')`. | `lib/core/network/api_client.dart`, `lib/core/widgets/app_image.dart` |
| 8 | **Warning** | iPad target enabled without iPad layout testing (`TARGETED_DEVICE_FAMILY = "1,2"`) (Guideline 2.4.1) | Project targeted both iPhone and iPad, which requires iPad screenshots and iPad UI review. | Restricted `TARGETED_DEVICE_FAMILY` to `"1"` (iPhone only) across `Debug`, `Release`, and `Profile`. | `ios/Runner.xcodeproj/project.pbxproj` |

---

## Remaining Manual / App Store Connect Checklist (Before Submitting)

1. **Production Domain (`ApiConfig.defaultServerUrl`)**:
   - Currently `lib/core/config/api_config.dart` falls back to `https://xrvchha4brib1ubwhpdr54me.200.234.46.28.sslip.io`. Before final App Store submission, point this to your branded production domain (e.g., `https://api.flaunze.app`) or pass `--dart-define=API_BASE_URL=https://api.flaunze.app` when building.
2. **Backend Delete Account Endpoint**:
   - Ensure your backend implements `DELETE /api/profile` (or `DELETE /api/me`) for customers and `DELETE /api/designer/account` (or `DELETE /api/me`) for designers so account deletion permanently removes/deactivates the account on the server.
3. **Public Privacy Policy URL**:
   - In App Store Connect, provide a live `https://` Privacy Policy URL (e.g., `https://flaunze.com/privacy`) matching the in-app Privacy Policy (`help@flaunze.com`).
4. **App Review Test Credentials**:
   - Provide a working non-mock reviewer account in App Store Connect's *App Review Information* notes (or ensure Guest browsing via **Skip** works smoothly against your live backend).
