import 'package:flutter/material.dart';

/// Colour tokens taken from the Figma designs.
abstract final class AppColors {
  static const Color forest = Color(0xFF0C2219);
  static const Color forestDeep = Color(0xFF0E2F24);
  static const Color ink = Color(0xFF0C231C);
  static const Color inkSoft = Color(0xFF1F2937);

  static const Color cream = Color(0xFFF8F6F0);
  static const Color creamWarm = Color(0xFFFAF8F3);
  static const Color creamSoft = Color(0xFFF9F6F1);
  static const Color creamTint = Color(0xFFFAF4EA);

  static const Color gold = Color(0xFFA47E3B);
  static const Color goldLight = Color(0xFFF5DFAD);
  static const Color goldDark = Color(0xFFE2B65E);
  static const Color goldLabel = Color(0xFFC59D5F);

  static const Color border = Color(0xFFE5E3D8);
  static const Color borderSoft = Color(0x1F0C2219); // forest @ 12%
  static const Color borderCard = Color(0xFFECE7E2);

  static const Color mutedGrey = Color(0xFF6B7280);
  static const Color mutedWarm = Color(0xFF7C786E);
  static const Color mutedGreen = Color(0xFF5A6B62);
  static const Color mutedSage = Color(0xFF606F69);

  static const Color successBg = Color(0xFFD1E7DC);
  static const Color successText = Color(0xFF0F5132);
  static const Color successCircle = Color(0xFFE3ECE6);

  // User home
  static const Color tealDeep = Color(0xFF062F29);
  static const Color taupe = Color(0xFF8C857B);
  static const Color goldBright = Color(0xFFC29B38);
  static const Color borderWarm = Color(0xFFE6E2D8);
  static const Color borderBell = Color(0xFFF0EBE4);
  static const Color borderRow = Color(0xFFF2EDE4);
  static const Color borderTag = Color(0xFFE6E0D8);
  static const Color tagFill = Color(0xFFF3EFE7);
  static const Color tagText = Color(0xFF5C564F);
  static const Color tagTextStrong = Color(0xFF5A554F);
  static const Color metaText = Color(0xFF706D67);
  static const Color chipBg = Color(0xFFFAF8F5);
  static const Color navActive = Color(0xFFE6EEEC);
  static const Color pageBg = Color(0xFFF9F6F1);

  // Bookings + Profile
  static const Color pine = Color(0xFF0A2D27);
  static const Color slate = Color(0xFF6E7A77);
  static const Color borderCool = Color(0xFFE6EAE8);
  static const Color chipInactive = Color(0xFFF0EFEA);
  static const Color promoBg = Color(0xFFE8EDE9);
  static const Color statusBg = Color(0xFFEAF5F2);
  static const Color statusText = Color(0xFF0E5A4D);
  static const Color goldSoft = Color(0xFFD1AF84);
  static const Color profileHeader = Color(0xFF0B3724);
  static const Color profileBanner = Color(0xFFE9F0E9);
  static const Color metricBg = Color(0xFFFAF5EE);
  static const Color menuBorder = Color(0xFFF0EAE1);
  static const Color textStrong = Color(0xFF111111);
  static const Color textMuted = Color(0xFF666666);
  static const Color danger = Color(0xFFB3261E);

  // Password recovery screens
  static const Color paper = Color(0xFFF9F7F3);
  static const Color greenInk = Color(0xFF16352B);
  static const Color bush = Color(0xFF123D2F);
  static const Color como = Color(0xFF053E2F);
  static const Color bone = Color(0xFFE7DDC8);
  static const Color boneDark = Color(0xFFE2D8BF);
  static const Color mist = Color(0xFFEEF4F0);
  static const Color eyebrow = Color(0xFF8C9186);
  static const Color flint = Color(0xFF6D6A5C);
  static const Color lemon = Color(0xFF9A988C);
  static const Color brandy = Color(0xFFC8912F);
  static const Color blobGreen = Color(0xFFDBE6DE);
  static const Color blobSand = Color(0xFFE7DCC0);

  // Designer onboarding (sign up, verification, store setup)
  static const Color fieldBorderWarm = Color(0xFFE5E1DB);
  static const Color graySage = Color(0xFF606C66);
  static const Color inkDeep = Color(0xFF092C1F);
  static const Color mutedStone = Color(0xFF6E7672);
  static const Color placeholderSage = Color(0xFF9BA4A0);
  static const Color borderStone = Color(0xFFE2E5E1);
  static const Color requiredRed = Color(0xFFD94A38);
  static const Color stepIdle = Color(0xFFEBEFEA);
  static const Color emeraldDeep = Color(0xFF043327);
  static const Color mutedMoss = Color(0xFF637471);
  static const Color borderMoss = Color(0xFFDCE3DF);
  static const Color inkMoss = Color(0xFF182421);
  static const Color chipMoss = Color(0xFFEBF1EE);
  static const Color errorRed = Color(0xFFD34343);
  static const Color dashedMoss = Color(0xFFA3B3AE);
  static const Color stepLine = Color(0xFFE4ECE9);
  static const Color citrine = Color(0xFFFBF3E2);
  static const Color zombie = Color(0xFFE6CF9C);
  static const Color satinLinen = Color(0xFFE3DED2);

  /// Locked step circle on the verification screen.
  static const Color stepLocked = Color(0xFFEEF2EE);
  static const Color haze = Color(0xFFEEF0E6);

  // Store setup: portfolio, preview, store live
  static const Color pineInk = Color(0xFF0B3022);
  static const Color pineDeep = Color(0xFF052E21);
  static const Color stepGrey = Color(0xFFE1E6E1);
  static const Color stepGreyText = Color(0xFF97A49E);
  static const Color dropzoneBorder = Color(0xFFC3CEC9);
  static const Color grey70 = Color(0xFF707070);
  static const Color charcoal = Color(0xFF2B2B2B);
  static const Color sandBorder = Color(0xFFDDD7CE);
  static const Color sandFill = Color(0xFFF7F2EB);
  static const Color cardLine = Color(0xFFEAE6DF);
  static const Color goldMuted = Color(0xFFC59B63);
  static const Color stormDust = Color(0xFF66665F);
  static const Color corduroy = Color(0xFF5D635F);
  static const Color oceanGreen = Color(0xFF4CAF7D);

  // User search screen
  static const Color springWood = Color(0xFFF8F6F1);
  static const Color ironside = Color(0xFF6F6F6A);
  static const Color boulder = Color(0xFF757575);
  static const Color heavyMetal = Color(0xFF1B1B1A);
  static const Color fuscous = Color(0xFF4A4A48);
  static const Color cararra = Color(0xFFECEBE8);
  static const Color rope = Color(0xFF94651C);
  static const Color cinnabar = Color(0xFFE0352B);

  // Search results + designer profile
  static const Color foggyGray = Color(0xFFCFC9BB);
  static const Color merino = Color(0xFFF3ECE1);
  static const Color pearlBush = Color(0xFFF0ECE3);
  static const Color cardBg = Color(0xFFFBFAF7);
  static const Color grayNurse = Color(0xFFE9EFE9);
  static const Color diSerria = Color(0xFFD9A94F);
  static const Color deepFir = Color(0xFF052E21);
  static const Color twine = Color(0xFFC59B63);
  static const Color mineShaft = Color(0xFF2B2B2B);
  static const Color dove = Color(0xFF707070);
  static const Color serviceBorder = Color(0xFFEAE6DF);

  // Book appointment + confirmation
  static const Color vistaWhite = Color(0xFFFDFCFA);
  static const Color sandCard = Color(0xFFF3EFE6);
  static const Color borderSand = Color(0xFFEBE6DB);
  static const Color dividerSand = Color(0xFFE9E4D9);
  static const Color borderIvory = Color(0xFFECE7DC);
  static const Color mintCircle = Color(0xFFE6EDE8);
  static const Color mintHalo = Color(0xFFE3EBE5);

  // Feed
  static const Color feedInk = Color(0xFF101816);
  static const Color feedMuted = Color(0xFF768187);
  static const Color feedHint = Color(0xFFA4ADB2);
  static const Color feedBorder = Color(0xFFE8E6E2);
  static const Color feedDivider = Color(0xFFEDEDEB);
  static const Color copper = Color(0xFFB46A17);
  static const Color chipTeal = Color(0xFF0A493F);
  static const Color tagMint = Color(0xFFF1F4F1);
  static const Color tagTeal = Color(0xFF063E35);
  static const Color likeRed = Color(0xFFFF3347);

  // Portfolio + collection gallery
  static const Color ivory = Color(0xFFFCFBF8);
  static const Color portfolioInk = Color(0xFF082D30);
  static const Color galleryInk = Color(0xFF103438);
  static const Color portfolioSubtitle = Color(0xFF43475A);
  static const Color photoCount = Color(0xFF8A8B97);
  static const Color galleryCount = Color(0xFF85858F);
  static const Color openButton = Color(0xFFF6F1E8);
  static const Color copperChevron = Color(0xFFA86A10);
  static const Color sheetBackdrop = Color(0xFF7C7D7A);

  /// Shown while a picture loads or when it is missing.
  static const Color imagePlaceholder = Color(0xFFE9E2D8);
}
