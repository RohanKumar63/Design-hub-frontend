import 'package:flutter/material.dart';

/// The app's colours.
///
/// Every colour in the app comes from here, by role (`primary`,
/// `textSecondary`, `border`, `error`, …). Every value is one the app already
/// used; COLOR_AUDIT.md maps the old per-screen colours to their roles.
/// Contrast is on the page background ([background]) unless noted.
///
/// Don't add per-screen colours; pick the role. The few special cases at the
/// bottom (logo artwork, dashboard banner, video background, social brands)
/// are not palette roles and must not be reused elsewhere.
abstract final class AppColors {
  // ── Brand ───────────────────────────────────────────────────────────────

  /// Filled buttons, active tabs, selected chips, brand highlights.
  /// 11.3:1 on the page; white on it is 12.1:1.
  static const Color primary = Color(0xFF123D2F);

  /// Pale tint of [primary]: selected nav item, selected chip, icon circles.
  static const Color primaryLight = Color(0xFFEBF1EE);

  /// Deepest brand green: logo, pressed states, dark panels. Also
  /// [textPrimary].
  static const Color primaryDark = Color(0xFF0C2219);

  /// Text and icons on [primary] / [primaryDark].
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Gold accent for text, links and eyebrows (5.0:1).
  static const Color secondary = Color(0xFF8A6420);

  /// Gold for fills, dividers, stars and dots. Not for text (2.6:1).
  static const Color secondaryFill = Color(0xFFC8912F);

  /// Pale gold: badges, highlights, action text on dark green (9.2:1).
  static const Color secondaryLight = Color(0xFFF5DFAD);

  /// Text and icons on [secondary].
  static const Color onSecondary = Color(0xFFFFFFFF);

  // ── Surfaces ────────────────────────────────────────────────────────────

  /// Page / scaffold background: a soft warm grey, so the white cards
  /// (raised with [cardShadow], no outline) stand out from it.
  static const Color background = Color(0xFFF5F3EF);

  /// Login, sign-up and welcome pages keep their original ivory page.
  static const Color authBackground = Color(0xFFF9F7F3);

  /// Sheets, dialogs, raised panels.
  static const Color surface = Color(0xFFFFFFFF);

  /// Warm fill: chips, search box, segmented controls, info panels.
  static const Color surfaceVariant = Color(0xFFF3EFE7);

  /// Cards.
  static const Color card = Color(0xFFFFFFFF);

  /// Shown while a picture loads or when it is missing.
  static const Color imagePlaceholder = Color(0xFFE9E2D8);

  // ── Text ────────────────────────────────────────────────────────────────

  /// Headings and primary text (15.6:1).
  static const Color textPrimary = primaryDark;

  /// Paragraphs and longer descriptions (8.2:1).
  static const Color textBody = Color(0xFF4A4A48);

  /// Captions, meta, labels, inactive tabs (5.4:1; 5.0:1 on tints).
  static const Color textSecondary = Color(0xFF66665F);

  /// Placeholders in fields on white or the page (4.7:1). On tinted fills
  /// use [textSecondary].
  static const Color textHint = Color(0xFF746E66);

  /// Disabled labels and unavailable days (3.1:1, exempt from WCAG).
  static const Color textDisabled = Color(0xFF8C8C8C);

  // ── Lines ───────────────────────────────────────────────────────────────

  /// Card and field outlines.
  static const Color border = Color(0xFFE3DED2);

  /// Inputs that need to stand out, switches when off, dashed drop zones.
  static const Color borderStrong = Color(0xFFCFC9BB);

  /// Between list rows and sections.
  static const Color divider = Color(0xFFEFEBE4);

  // ── Status ──────────────────────────────────────────────────────────────

  /// Confirmed, completed, verified, saved (8.7:1).
  static const Color success = Color(0xFF0F5132);
  static const Color successBg = Color(0xFFE8F5E9);

  /// Warning icons and fills (3.9:1, icons only).
  static const Color warning = Color(0xFFB46A17);

  /// Warning text (4.7:1).
  static const Color warningText = Color(0xFF94651C);
  static const Color warningBg = Color(0xFFFDF0E3);

  /// Errors, destructive actions, required stars (6.1:1; 6.0:1 on [errorBg]).
  static const Color error = Color(0xFFB3261E);
  static const Color errorBg = Color(0xFFFDF2F2);

  /// Upcoming, informational (5.1:1).
  static const Color info = Color(0xFF2B6CB0);
  static const Color infoBg = Color(0xFFEAF2FC);

  /// Category accent for icons and fills: booking requests, some
  /// notification icons (4.7:1 on the page, 3:1+ on tints).
  static const Color accent = Color(0xFF7B55D9);

  /// [accent] text, also on [accentBg] (8.5:1).
  static const Color accentText = Color(0xFF5826AE);
  static const Color accentBg = Color(0xFFF0EBFC);

  /// Liked heart and unread dots only.
  static const Color like = Color(0xFFFF3347);

  // ── Overlays and shadows ────────────────────────────────────────────────

  /// Light scrim over photos so white text stays readable.
  static const Color scrimLight = Color(0x33000000); // black 20 %

  /// Modal barriers, image overlays, pills on video.
  static const Color scrim = Color(0x59000000); // black 35 %

  /// Heavy scrim: behind full-screen media captions.
  static const Color scrimStrong = Color(0xB3000000); // black 70 %

  /// Brand-tinted overlay on photos (counters, buttons on images).
  static const Color photoScrim = Color(0x99123D2F); // primary 60 %

  /// Card and bar shadows.
  static const Color shadow = Color(0x0F0C2219); // primaryDark 6 %

  /// Soft card shadow: a wide, faint one plus a tight contact one
  /// ([AppDecor.cardShadows]).
  static const Color cardShadow = Color(0x140C2219); // primaryDark 8 %
  static const Color cardShadowTight = Color(0x0A0C2219); // primaryDark 4 %

  /// Secondary text and icons on dark media / scrims (white 80 %).
  static const Color onScrimMuted = Color(0xCCFFFFFF);

  /// Hairlines and pill outlines on dark media / scrims (white 25 %).
  static const Color onScrimLine = Color(0x40FFFFFF);

  // ── Special cases (artwork and third-party brands, not palette roles) ──

  /// Logo emblem glow and inner disc (part of the logo artwork).
  /// Opening animation background (matches the GIF and the native launch
  /// screen, so there is no flash between them).
  static const Color splashBackground = Color(0xFFFEFCFF);

  static const Color logoGlow = Color(0xFFFAF5EB);
  static const Color logoInner = Color(0xFFF4F1E6);

  /// Designer dashboard banner: brown matched to the store photo, and the
  /// shading that fades the photo into the text side.
  static const Color bannerBrown = Color(0xFF7B4B2E);
  static const Color bannerShadeStart = Color(0xB0513422);
  static const Color bannerShadeMid = Color(0x875C3B2C);
  static const Color bannerShadeEnd = Color(0x00201409);

  /// Behind full-screen video (reels).
  static const Color mediaBackground = Color(0xFF0B0F0D);

  /// Social network brand colours.
  static const Color youtube = Color(0xFFFF0000);
  static const Color facebook = Color(0xFF1877F2);
  static const Color pinterest = Color(0xFFE60023);
  static const Color socialOther = Color(0xFF171515);
}
