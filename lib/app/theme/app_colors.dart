import 'package:flutter/material.dart';

/// Colour tokens taken from the Figma designs.
abstract final class AppColors {
  /// Gold for text and links on the light backgrounds (5.0:1 on the page,
  /// WCAG AA). The lighter golds stay for fills, stars and badges only.
  static const Color goldText = Color(0xFF8A6420);

  /// Background of the "Soon" tag on features that are not built yet.
  static const Color soonBg = Color(0xFFF3EAD8);

  /// Around the centred page column on tablets / landscape (`AppFrame`).
  static const Color frameBg = Color(0xFFECE6DC);

  /// Circle behind the icon of an empty / error state.
  static const Color stateIconBg = Color(0xFFEAF0EC);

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

  static const Color mutedGrey = Color(0xFF69707D);
  static const Color mutedWarm = Color(0xFF726E65);
  static const Color mutedGreen = Color(0xFF5A6B62);
  static const Color mutedSage = Color(0xFF606F69);

  static const Color successBg = Color(0xFFD1E7DC);
  static const Color successText = Color(0xFF0F5132);
  static const Color successCircle = Color(0xFFE3ECE6);

  // User home
  static const Color tealDeep = Color(0xFF062F29);
  static const Color taupe = Color(0xFF746E66);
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
  static const Color slate = Color(0xFF66716F);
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
  static const Color eyebrow = Color(0xFF6D7169);
  static const Color flint = Color(0xFF6D6A5C);
  static const Color lemon = Color(0xFF727068);
  static const Color brandy = Color(0xFFC8912F);
  static const Color blobGreen = Color(0xFFDBE6DE);
  static const Color blobSand = Color(0xFFE7DCC0);

  // Designer onboarding (sign up, verification, store setup)
  static const Color fieldBorderWarm = Color(0xFFE5E1DB);
  static const Color graySage = Color(0xFF606C66);
  static const Color inkDeep = Color(0xFF092C1F);
  static const Color mutedStone = Color(0xFF6A716D);
  static const Color placeholderSage = Color(0xFF6B716E);
  static const Color borderStone = Color(0xFFE2E5E1);
  static const Color requiredRed = Color(0xFFD94A38);
  static const Color stepIdle = Color(0xFFEBEFEA);
  static const Color emeraldDeep = Color(0xFF043327);
  static const Color mutedMoss = Color(0xFF637471);
  static const Color borderMoss = Color(0xFFDCE3DF);
  static const Color inkMoss = Color(0xFF182421);
  static const Color chipMoss = Color(0xFFEBF1EE);
  static const Color errorRed = Color(0xFFC63F3F);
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
  static const Color boulder = Color(0xFF6F6F6F);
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

  // Designer panel: shell, dashboard (680:54)
  static const Color panelBg = Color(0xFFFAF9F6);
  static const Color panelTeal = Color(0xFF004F48);
  static const Color panelNavy = Color(0xFF111C30);
  static const Color panelMuted = Color(0xFF5E737C);
  static const Color panelBanner = Color(0xFF7B4B2E);
  static const Color panelCardLine = Color(0xFFF0EEEA);
  static const Color tileMint = Color(0xFFF0F6F3);
  static const Color tilePeach = Color(0xFFFCF3EB);
  static const Color tileLavender = Color(0xFFF4F0FF);
  static const Color tileBlush = Color(0xFFFFF0F2);
  static const Color iconOrange = Color(0xFFFF7900);
  static const Color iconViolet = Color(0xFFA05CFF);
  static const Color iconRose = Color(0xFFFF4D6B);
  static const Color navLabel = Color(0xFF5A6B63);
  static const Color navLabelActive = Color(0xFF043B2E);
  static const Color navActiveMint = Color(0xFFE5F6EE);
  static const Color badgeRed = Color(0xFFE53E3E);

  // Designer booking history (124:2032)
  static const Color historyGreen = Color(0xFF0A3B2A);
  static const Color historyMuted = Color(0xFF636E66);
  static const Color historyInk = Color(0xFF1D2B22);
  static const Color historyLine = Color(0xFFE1E6E2);
  static const Color calendarBtn = Color(0xFFE6EDE9);
  static const Color completedBg = Color(0xFFE9F5ED);
  static const Color completedText = Color(0xFF1F7843);
  static const Color upcomingBg = Color(0xFFEAF2FC);
  static const Color upcomingText = Color(0xFF2B6CB0);
  static const Color cancelledBg = Color(0xFFFCEBEC);
  static const Color cancelledText = Color(0xFFC53030);
  static const Color summaryBg = Color(0xFFF4F8F6);
  static const Color summaryLine = Color(0xFFD5E5DF);

  // Designer booking details (125:5)
  static const Color detailsGreen = Color(0xFF0B4A36);
  static const Color confirmedBg = Color(0xFFE8F5E9);
  static const Color confirmedText = Color(0xFF1B5E20);
  static const Color gray100 = Color(0xFFF3F4F6);
  static const Color gray200 = Color(0xFFE5E7EB);
  static const Color returningBg = Color(0xFFE2F0EC);
  static const Color returningText = Color(0xFF0F5F49);
  static const Color roseBg = Color(0xFFFDF2F2);
  static const Color rose = Color(0xFFEF4444);
  static const Color emeraldBg = Color(0xFFECFDF5);
  static const Color emerald = Color(0xFF10B981);
  static const Color blueBg = Color(0xFFEFF6FF);
  static const Color blue = Color(0xFF3B82F6);
  static const Color indigoBg = Color(0xFFEEF2F6);
  static const Color indigo = Color(0xFF4F46E5);
  static const Color purpleBg = Color(0xFFFAF5FF);
  static const Color purple = Color(0xFF8B5CF6);
  static const Color requestBg = Color(0xFFF9F5FF);
  static const Color requestText = Color(0xFF5826AE);
  static const Color tealBg = Color(0xFFF0FDFA);
  static const Color teal = Color(0xFF14B8A6);

  // Designer manage services (125:481)
  static const Color servicesGreen = Color(0xFF003E2D);
  static const Color servicesInk = Color(0xFF1C2421);
  static const Color servicesMuted = Color(0xFF616B66);
  static const Color servicesLine = Color(0xFFE8E7E3);
  static const Color chipStone = Color(0xFFF1EFEB);
  static const Color chipStoneText = Color(0xFF555E59);
  static const Color activeBg = Color(0xFFE1F2ED);
  static const Color activeText = Color(0xFF006B4D);
  static const Color inactiveBg = Color(0xFFFCECE7);
  static const Color inactiveText = Color(0xFFC84B31);
  static const Color draftBg = Color(0xFFEAEAE8);
  static const Color viewBtnBg = Color(0xFFEBF5F0);
  static const Color toggleOff = Color(0xFFB2B9B5);

  // Designer profile (104:4) + edit profile (124:5)
  static const Color profileInk = Color(0xFF0B3724);
  static const Color profileText = Color(0xFF55685B);
  static const Color profileLine = Color(0xFFE1EAE5);
  static const Color profileRowIcon = Color(0xFFEBF2EE);
  static const Color profileRowInk = Color(0xFF0F1A13);
  static const Color verifiedBg = Color(0xFFE8F5E9);
  static const Color verifiedText = Color(0xFF2E7D32);
  static const Color deleteBg = Color(0xFFFCECEB);
  static const Color deleteLine = Color(0xFFF9D6D5);
  static const Color deleteIconBg = Color(0xFFFFF1F0);
  static const Color deleteText = Color(0xFFC0392B);
  static const Color editBg = Color(0xFFFAF8F5);
  static const Color editGreen = Color(0xFF063D32);
  static const Color editInk = Color(0xFF1E2D27);
  static const Color editMuted = Color(0xFF66716D);
  static const Color editLine = Color(0xFFE2DDD5);
  static const Color editChip = Color(0xFFEFECE5);
  static const Color requiredStar = Color(0xFFD32F2F);

  // Designer account settings: notifications (124:640), change password
  // (124:891), delete account (124:1070), account deleted (124:1250)
  static const Color settingsGreen = Color(0xFF073E31);
  static const Color settingsInk = Color(0xFF0A251C);
  static const Color settingsMuted = Color(0xFF617187);
  static const Color settingsLine = Color(0xFFE8E6E0);
  static const Color settingsTint = Color(0xFFEDF5F2);
  static const Color switchOff = Color(0xFFCBD5E1);
  static const Color passwordGreen = Color(0xFF004633);
  static const Color passwordInk = Color(0xFF15201C);
  static const Color passwordMuted = Color(0xFF566560);
  static const Color passwordLine = Color(0xFFD3DFDC);
  static const Color passwordPanel = Color(0xFFF2F6F4);
  static const Color passwordIconBg = Color(0xFFE0ECE8);
  static const Color passwordCheckBg = Color(0xFFF4F7F5);
  static const Color deleteInk = Color(0xFF0E3025);
  static const Color deleteMuted = Color(0xFF52665E);
  static const Color deleteCardLine = Color(0xFFE9E5DE);
  static const Color warnBg = Color(0xFFFDF2F2);
  static const Color warnLine = Color(0xFFFDE8E8);
  static const Color warnIconBg = Color(0xFFFDE2E2);
  static const Color warnTitle = Color(0xFF990000);
  static const Color deleteRed = Color(0xFFBB4B47);
  static const Color altPanel = Color(0xFFF4F1EA);
  static const Color altIconBg = Color(0xFFE8F1EC);
  static const Color deletedGreen = Color(0xFF044238);
  static const Color deletedMuted = Color(0xFF5E706A);
  static const Color deletedSoft = Color(0xFF66726D);
  static const Color deletedCircle = Color(0xFFE1EFEA);
  static const Color deletedCloud = Color(0xFFE2ECE9);
  static const Color deletedBadge = Color(0xFF097969);
  static const Color mailCardBg = Color(0xFFF0F7F4);
  static const Color mailIconBg = Color(0xFFE5F2F0);
  static const Color byeCardBg = Color(0xFFFAF0F2);
  static const Color byeIconBg = Color(0xFFFCDCE2);
  static const Color byeHeart = Color(0xFFE11D48);

  // Designer help & support (125:1524) + article card (125:1324)
  static const Color supportInk = Color(0xFF0F3730);
  static const Color supportDark = Color(0xFF1A202C);
  static const Color supportBody = Color(0xFF4A5568);
  static const Color supportMuted = Color(0xFF637184);
  static const Color supportLine = Color(0xFFE2E8F0);
  static const Color supportCallCard = Color(0xFFF1F1F1);
  static const Color supportPhoneBg = Color(0xFFD1F5EC);
  static const Color supportNumberLine = Color(0xFFD1EAE0);
  static const Color supportInfoBg = Color(0xFFFFF2F2);
  static const Color supportInfoIconBg = Color(0xFFFEE2E2);
  static const Color supportInfoRed = Color(0xFFC93B3B);
  static const Color articleInk = Color(0xFF0F2D20);
  static const Color articleGreen = Color(0xFF0F5234);
  static const Color articleBody = Color(0xFF4A5D54);
  static const Color articleMuted = Color(0xFF64736C);
  static const Color articleLine = Color(0xFFE5EBE5);
  static const Color articleTint = Color(0xFFE8F5EE);
  static const Color articleTintStrong = Color(0xFFD1F2E5);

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
  static const Color feedMuted = Color(0xFF677075);
  static const Color feedHint = Color(0xFF6B7074);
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
  static const Color photoCount = Color(0xFF6E6F79);
  static const Color galleryCount = Color(0xFF6E6E77);
  static const Color openButton = Color(0xFFF6F1E8);
  static const Color copperChevron = Color(0xFFA86A10);
  static const Color sheetBackdrop = Color(0xFF7C7D7A);

  // Reel player (drawn over photos/video)
  static const Color reelBackground = Color(0xFF0B0F0D);
  static const Color reelScrim = Color(0xB3000000);
  static const Color reelPill = Color(0x59000000);
  static const Color reelPillBorder = Color(0x40FFFFFF);
  static const Color reelMuted = Color(0xCCFFFFFF);

  // Services page + service popup
  static const Color whiteRock = Color(0xFFEFEADF);
  static const Color sisal = Color(0xFFD9D3C6);
  static const Color searchSand = Color(0xFFF1EEE6);
  static const Color pampas = Color(0xFFF3F1EA);
  static const Color pampasBorder = Color(0xFFE7E2D6);
  static const Color moonMist = Color(0xFFDCD6C8);
  static const Color serviceScrim = Color(0xA8153027); // 66%
  static const Color photoButton = Color(0x8C153027); // 55%
  static const Color photoCounter = Color(0x99153027); // 60%

  // Designer content: Create / Edit Post & Reel, action sheets
  static const Color editorBg = Color(0xFFFCFBF8);
  static const Color editorField = Color(0xFFFFFDFC);
  static const Color editorBorder = Color(0xFFE6E8E8);
  static const Color editorInk = Color(0xFF12384A);
  static const Color editorMuted = Color(0xFF647083);
  static const Color editorChip = Color(0xFFF2F5F7);
  static const Color editorDanger = Color(0xFFD62839);
  static const Color sheetInk = Color(0xFF11252A);
  static const Color sheetMuted = Color(0xFF66706E);
  static const Color sheetBorder = Color(0xFFE8ECEA);
  static const Color sheetClose = Color(0xFFF0F3F2);
  static const Color sheetHandle = Color(0xFFB7BCBA);
  static const Color sheetDangerBg = Color(0xFFFDE5E7);
  static const Color sheetDanger = Color(0xFFDD1421);
  static const Color toolSelected = Color(0xFFE6F0EF);

  // Designer: Add / Edit Service (Figma 125:811)
  static const Color serviceFormBg = Color(0xFFFAF9F5);
  static const Color serviceFormLine = Color(0xFFE2E8F0);
  static const Color serviceFormInk = Color(0xFF091E1A);
  static const Color serviceFormMuted = Color(0xFF5D746F);
  static const Color serviceFormStar = Color(0xFFE11D48);
  static const Color serviceFormTitle = Color(0xFF053E32);
  static const Color uploadZone = Color(0xFFF7FAFC);
  static const Color uploadDash = Color(0xFFCBD5E0);
  static const Color publishTint = Color(0xFFE6F2ED);

  // Designer: My Portfolio + Edit Portfolio Image (Figma 125:994, 108:4)
  static const Color portfolioPageBg = Color(0xFFFAF9F6);
  static const Color portfolioFormInk = Color(0xFF1A1A1A);
  static const Color portfolioFormMuted = Color(0xFF666666);
  static const Color portfolioFormLine = Color(0xFFCDDDD5);
  static const Color portfolioFormStar = Color(0xFFD93838);
  static const Color portfolioTeal = Color(0xFF00423A);
  static const Color portfolioTint = Color(0xFFEBF5F2);
  static const Color portfolioToggleSub = Color(0xFF1E544D);

  // Designer: Notifications (Figma 128:6)
  static const Color notifInk = Color(0xFF16352B);
  static const Color notifMuted = Color(0xFF5F6B66);
  static const Color notifTime = Color(0xFF69726E);
  static const Color notifDivider = Color(0xFFEFEDE7);
  static const Color notifChip = Color(0xFFEDEBE5);
  static const Color notifGreen = Color(0xFF2E8B57);
  static const Color notifGreenBg = Color(0xFFE7F4EC);
  static const Color notifBlue = Color(0xFF2F6FDB);
  static const Color notifBlueBg = Color(0xFFE7EFFD);
  static const Color notifOrange = Color(0xFFE07A1F);
  static const Color notifOrangeBg = Color(0xFFFDF0E3);
  static const Color notifRed = Color(0xFFD9443A);
  static const Color notifRedBg = Color(0xFFFCE9E7);
  static const Color notifViolet = Color(0xFF7B55D9);
  static const Color notifVioletBg = Color(0xFFF0EBFC);

  // Designer: My Availability (Figma 256:608)
  static const Color availBg = Color(0xFFF6F8F5);
  static const Color availMuted = Color(0xFF5D635F);
  static const Color availLine = Color(0xFFE3EBE5);
  static const Color availButtonLine = Color(0xFFCFDCD3);
  static const Color availChip = Color(0xFFE6EFE9);
  static const Color availSlotBg = Color(0xFFF6FAF7);
  static const Color availSlotLabel = Color(0xFF6B716D);
  static const Color availOff = Color(0xFF8C918D);
  static const Color availOffChip = Color(0xFFF1F2F1);
  static const Color availOffLine = Color(0xFFE3E6E3);
  static const Color availDivider = Color(0xFFEEF2EE);

  // Designer: Booking Calendar + Add Unavailable Time (124:1385, 124:1800)
  static const Color calBg = Color(0xFFFAF8F3);
  static const Color calGreen = Color(0xFF063C2E);
  static const Color calLine = Color(0xFFEFEBE4);
  static const Color calInk = Color(0xFF111111);
  static const Color calMuted = Color(0xFF666666);
  static const Color calFaint = Color(0xFF8C8C8C);
  static const Color calBooked = Color(0xFF1E9E6A);
  static const Color calBlocked = Color(0xFFA8A8A8);
  static const Color unavGreen = Color(0xFF004D3F);
  static const Color unavTint = Color(0xFFE6F4F0);
  static const Color unavLine = Color(0xFFE5E7EB);
  static const Color unavInk = Color(0xFF1F2937);
  static const Color unavMuted = Color(0xFF69707D);
  static const Color unavFaint = Color(0xFF9CA3AF);

  // User account pages (Figma 788:21195 … 788:22875)
  static const Color acctBg = Color(0xFFFCFAF6);
  static const Color acctInk = Color(0xFF0C192A);
  static const Color acctMuted = Color(0xFF627185);
  static const Color acctGreen = Color(0xFF00543D);
  static const Color acctTint = Color(0xFFEDF2EB);
  static const Color acctTintStrong = Color(0xFFE1EBDE);
  static const Color acctLine = Color(0xFFEEECE7);
  static const Color acctSection = Color(0xFF0B3937);
  static const Color acctSave = Color(0xFF0B4939);
  static const Color acctBody = Color(0xFF283D4B);
  static const Color acctMapBg = Color(0xFFEFF3EC);
  static const Color acctAllowBg = Color(0xFFF1F3EC);
  static const Color acctDanger = Color(0xFFE20000);
  static const Color acctDangerBg = Color(0xFFFDECE9);
  static const Color acctDangerTint = Color(0xFFFCDEDA);

  /// Shown while a picture loads or when it is missing.
  static const Color imagePlaceholder = Color(0xFFE9E2D8);
}
