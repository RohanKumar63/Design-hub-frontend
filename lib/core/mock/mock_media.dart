/// Real photos (Unsplash CDN) and reel videos (Pexels CDN) for the mock
/// backend. Photos are served from the Unsplash CDN
/// (images.unsplash.com, Unsplash License: free to use, no permission
/// needed). A real backend sends its own image URLs instead; screens load
/// them through `AppImage`, which caches them and shows a placeholder
/// while loading or offline.
abstract final class MockMedia {
  // ── Stores and banners ────────────────────────────────────────────────
  /// Photo by Ranmali Kirinde (unsplash.com/photos/NLxe33-GgVU).
  static const String storefront =
      'https://images.unsplash.com/photo-1761549924624-6a00e5dfabb7?w=1200&q=80&auto=format&fit=crop';

  /// Photo by Arto Suraj (unsplash.com/photos/YaQpzGHAdYs).
  static const String aarnaStorefront =
      'https://images.unsplash.com/photo-1783188223242-07c15cabbf18?w=1200&q=80&auto=format&fit=crop';

  /// Aarna Couture luxury editorial boutique banner
  static const String aarnaStorefrontAsset =
      'assets/images/aarna_store_banner.jpg';

  /// Aarna Singh fashion designer portrait
  static const String aarnaDesignerPortraitAsset =
      'assets/images/aarna_designer_portrait.jpg';

  /// Photo by Marcus Loke (unsplash.com/photos/xXJ6utyoSw0).
  static const String storeBanner =
      'https://images.unsplash.com/photo-1532453288672-3a27e9be9efd?w=1200&q=80&auto=format&fit=crop';

  /// Photo by Highlight Id (unsplash.com/photos/roHpoNuME1w).
  static const String profileBanner =
      'https://images.unsplash.com/photo-1573879500655-98f2012dd1db?w=1200&q=80&auto=format&fit=crop';

  /// Photo by A65 Design (unsplash.com/photos/1eJVSUfT5yA).
  static const String shopInterior =
      'https://images.unsplash.com/photo-1630905119003-329447458f85?w=800&q=80&auto=format&fit=crop';

  /// Photo by Abhishek Sharma (unsplash.com/photos/reZz3rNHBdQ).
  static const String aarnaPromo =
      'https://images.unsplash.com/photo-1724856604254-f7cf4e9c8f72?w=1200&q=80&auto=format&fit=crop';

  // ── Designer cards ────────────────────────────────────────────────────
  /// Photo by Saree Ghar (unsplash.com/photos/-4YUHtrI6rQ).
  static const String designerCard1 =
      'https://images.unsplash.com/photo-1746372283841-dbb3838f9935?w=800&q=80&auto=format&fit=crop';

  /// Photo by Bulbul Ahmed (unsplash.com/photos/AhQhEmtChu4).
  static const String designerCard2 =
      'https://images.unsplash.com/photo-1610047881689-fc68ff7b2a89?w=800&q=80&auto=format&fit=crop';

  /// Photo by Dras Koli (unsplash.com/photos/CXIT2LBJmjI).
  static const String designerCard3 =
      'https://images.unsplash.com/photo-1677691257005-9d69ab23f485?w=800&q=80&auto=format&fit=crop';

  // ── People ────────────────────────────────────────────────────────────
  /// Photo by Edward Howell (unsplash.com/photos/WaNG0PxGofc).
  static const String aarnaOwnerAvatar =
      'https://images.unsplash.com/photo-1619002117199-47c7f0427d21?w=256&q=80&auto=format&fit=crop';

  /// Photo by Sanju Pandita (unsplash.com/photos/EIrp4pTz3cU).
  static const String customerAvatar =
      'https://images.unsplash.com/photo-1729157661483-ed21901ed892?w=256&q=80&auto=format&fit=crop';

  /// Photo by Kunal Goswami (unsplash.com/photos/5DYuCuFgJBs).
  static const String nehaAvatar =
      'https://images.unsplash.com/photo-1607189200597-4d0923ef98c6?w=256&q=80&auto=format&fit=crop';

  /// Photo by Mukh Deep (unsplash.com/photos/keyVtzBagy8).
  static const String aayraAvatar =
      'https://images.unsplash.com/photo-1631005436794-ccaa79de61ba?w=256&q=80&auto=format&fit=crop';

  /// Photo by Mehedi Hasan (unsplash.com/photos/UnWadQg_Whc).
  static const String meherAvatar =
      'https://images.unsplash.com/photo-1739429942851-9083ee185d3d?w=256&q=80&auto=format&fit=crop';

  /// Photo by Christina Wocintechchat Com M (unsplash.com/photos/kXfBDl0fR1E).
  static const String sanaAvatar =
      'https://images.unsplash.com/photo-1573165850883-9b0e18c44bd2?w=256&q=80&auto=format&fit=crop';

  /// Photo by Oriol Casas (unsplash.com/photos/C7m7RSFONYc).
  static const String clientAvatar =
      'https://images.unsplash.com/photo-1463335361701-e90f4c5045d0?w=256&q=80&auto=format&fit=crop';

  // ── Reels ─────────────────────────────────────────────────────────────
  /// Photo by Pratham Kumar (unsplash.com/photos/9JWkbeM7NCY).
  static const String reel2 =
      'https://images.unsplash.com/photo-1711128640065-cdac1e385dc2?w=720&q=80&auto=format&fit=crop';

  // ── Services ──────────────────────────────────────────────────────────
  /// Photo by Bulbul Ahmed (unsplash.com/photos/arn2mcDxcEk).
  static const String serviceBridalStudio =
      'https://images.unsplash.com/photo-1629118477133-b8b1499f2b8a?w=800&q=80&auto=format&fit=crop';

  /// Photo by Bulbul Ahmed (unsplash.com/photos/A7H3qmJTNJc).
  static const String serviceSaree =
      'https://images.unsplash.com/photo-1609748340041-f5d61e061ebc?w=800&q=80&auto=format&fit=crop';

  /// Photo by Morgan Vander Hart (unsplash.com/photos/4LN38A_dny0).
  static const String serviceBlouseForm =
      'https://images.unsplash.com/photo-1572325879640-dd013c59c79c?w=800&q=80&auto=format&fit=crop';

  /// Photo by Arto Suraj (unsplash.com/photos/OsGg5pDBM9Y).
  static const String serviceBridalLehenga =
      'https://images.unsplash.com/photo-1722952908681-944d47e45853?w=800&q=80&auto=format&fit=crop';

  /// Photo by Shades By 43 (unsplash.com/photos/Rm9DL9DmGi4).
  static const String serviceCustomSaree =
      'https://images.unsplash.com/photo-1727430228383-aa1fb59db8bf?w=800&q=80&auto=format&fit=crop';

  /// Photo by Darling Arias (unsplash.com/photos/tX62O5F3AfU).
  static const String serviceBlouseDesign =
      'https://images.unsplash.com/photo-1578353022142-09264fd64295?w=800&q=80&auto=format&fit=crop';

  /// Photo by Ardy Arjun (unsplash.com/photos/scTC9VKQPkk).
  static const String serviceOccasionWear =
      'https://images.unsplash.com/photo-1668371679302-a8ec781e876e?w=800&q=80&auto=format&fit=crop';

  /// Photo by Skg Photography (unsplash.com/photos/CgkMFVGbhjo).
  static const String bridalLehenga =
      'https://images.unsplash.com/photo-1737514996852-e5c32a8d5987?w=800&q=80&auto=format&fit=crop';

  /// Photo by Abhishek Sharma (unsplash.com/photos/reZz3rNHBdQ).
  static const String bridalDetail =
      'https://images.unsplash.com/photo-1724856604254-f7cf4e9c8f72?w=800&q=80&auto=format&fit=crop';

  /// Photo by Sabesh Photography Ltd (unsplash.com/photos/njVir8eVq1M).
  static const String customSaree =
      'https://images.unsplash.com/photo-1679006831648-7c9ea12e5807?w=800&q=80&auto=format&fit=crop';

  /// Photo by Abhishek Sharma (unsplash.com/photos/sOga_fHfoek).
  static const String blouseDesign =
      'https://images.unsplash.com/photo-1724856604403-60304b28906c?w=800&q=80&auto=format&fit=crop';

  /// Photo by Ardy Arjun (unsplash.com/photos/pkqmkwkApgA).
  static const String lehengaCholi =
      'https://images.unsplash.com/photo-1649930055986-ca57250a7fd4?w=800&q=80&auto=format&fit=crop';

  /// Photo by Yogesh Shinde (unsplash.com/photos/gXWVyFpRCRU).
  static const String sherwani =
      'https://images.unsplash.com/photo-1729347917808-e3e35a462fec?w=800&q=80&auto=format&fit=crop';

  /// Photo by Victor Volkov (unsplash.com/photos/bJU1x3zHjy0).
  static const String fabricSelection =
      'https://images.unsplash.com/photo-1705248382842-e5c7fddde756?w=800&q=80&auto=format&fit=crop';

  // ── Portfolio and collections ─────────────────────────────────────────
  /// Photo by Simran Sood (unsplash.com/photos/0XS_oZrq5HM).
  static const String portfolio1 =
      'https://images.unsplash.com/photo-1645862755924-9f4e7f200b83?w=800&q=80&auto=format&fit=crop';

  /// Photo by The Behruz Theory (unsplash.com/photos/wusSGdCQQVA).
  static const String portfolio2 =
      'https://images.unsplash.com/photo-1729146768775-3662af38016e?w=800&q=80&auto=format&fit=crop';

  /// Photo by Arto Suraj (unsplash.com/photos/DuHE2A_yz8Q).
  static const String portfolio3 =
      'https://images.unsplash.com/photo-1697347811496-c57e2ddc0b94?w=800&q=80&auto=format&fit=crop';

  /// Photo by Arto Suraj (unsplash.com/photos/bPBxu6-blrU).
  static const String portfolio4 =
      'https://images.unsplash.com/photo-1783188223691-8a233ee51cd8?w=800&q=80&auto=format&fit=crop';

  /// Photo by Bulbul Ahmed (unsplash.com/photos/Uv0BoKKdxos).
  static const String featured1 =
      'https://images.unsplash.com/photo-1610047614301-13c63f00c032?w=800&q=80&auto=format&fit=crop';

  /// Photo by Bulbul Ahmed (unsplash.com/photos/jUEqikbT4o8).
  static const String featured2 =
      'https://images.unsplash.com/photo-1610047520958-b42ebcd2f6cb?w=800&q=80&auto=format&fit=crop';

  /// Photo by Naeem Ad (unsplash.com/photos/wN2ijql9HOs).
  static const String featured3 =
      'https://images.unsplash.com/photo-1721324807083-e9ddaa99310e?w=800&q=80&auto=format&fit=crop';

  /// Photo by Bella Pon Fruitsia (unsplash.com/photos/wcgCFUi_Zws).
  static const String collectionSaree =
      'https://images.unsplash.com/photo-1641699862936-be9f49b1c38d?w=800&q=80&auto=format&fit=crop';

  /// Photo by Kunal Goswami (unsplash.com/photos/dz0Q0FS_oTQ).
  static const String collectionFestive =
      'https://images.unsplash.com/photo-1574847872646-abff244bbd87?w=800&q=80&auto=format&fit=crop';

  /// Photo by Bernie Almanzar (unsplash.com/photos/8TI9Bxrm0XY).
  static const String collectionOccasion =
      'https://images.unsplash.com/photo-1601432093209-8af1fd74b054?w=800&q=80&auto=format&fit=crop';

  /// Photo by Yasamine June (unsplash.com/photos/U4Ewfl8ewq0).
  static const String collectionCustom =
      'https://images.unsplash.com/photo-1633655442356-ab2dbc69c772?w=800&q=80&auto=format&fit=crop';

  /// Photo by Bulbul Ahmed (unsplash.com/photos/xTrp1WOq2Do).
  static const String collectionBlouse =
      'https://images.unsplash.com/photo-1610030469983-98e550d6193c?w=800&q=80&auto=format&fit=crop';

  /// Photo by Tasnim Chowdhury (unsplash.com/photos/ojJDGZafBHA).
  static const String bridal01 =
      'https://images.unsplash.com/photo-1762201698238-bf412e297016?w=800&q=80&auto=format&fit=crop';

  /// Photo by Talha Hadi (unsplash.com/photos/YJqA-p-OtmM).
  static const String bridal02 =
      'https://images.unsplash.com/photo-1662714802102-9825504458ca?w=800&q=80&auto=format&fit=crop';

  /// Photo by Alok Verma (unsplash.com/photos/ohENjR9w0bk).
  static const String bridal03 =
      'https://images.unsplash.com/photo-1610173827043-9db50e0d8ef9?w=800&q=80&auto=format&fit=crop';

  /// Photo by Bernie Almanzar (unsplash.com/photos/bbE9VOyqKxo).
  static const String bridal04 =
      'https://images.unsplash.com/photo-1602210901882-071c6b9e239d?w=800&q=80&auto=format&fit=crop';

  /// Photo by Bernie Almanzar (unsplash.com/photos/lQuS8NkWETI).
  static const String bridal05 =
      'https://images.unsplash.com/photo-1601571103477-e477a2a61d05?w=800&q=80&auto=format&fit=crop';

  /// Photo by Bernie Almanzar (unsplash.com/photos/8R2cQmFoQIk).
  static const String bridal06 =
      'https://images.unsplash.com/photo-1601571115502-83ca3095735b?w=800&q=80&auto=format&fit=crop';

  /// Photo by Arto Suraj (unsplash.com/photos/d9RsO9BHFVQ).
  static const String bridal07 =
      'https://images.unsplash.com/photo-1722952934708-749c22eb2e58?w=800&q=80&auto=format&fit=crop';

  /// Photo by Arto Suraj (unsplash.com/photos/kp7XkkCLnlY).
  static const String bridal08 =
      'https://images.unsplash.com/photo-1722953544597-57a8ba8eed44?w=800&q=80&auto=format&fit=crop';

  /// Photo by Love Arya (unsplash.com/photos/SUwPo4ErQCc).
  static const String bridal09 =
      'https://images.unsplash.com/photo-1621801306185-8c0ccf9c8eb8?w=800&q=80&auto=format&fit=crop';

  /// Photo by Sean Williams (unsplash.com/photos/d-jyMeP6uNQ).
  static const String bridal10 =
      'https://images.unsplash.com/photo-1630526720753-aa4e71acf67d?w=800&q=80&auto=format&fit=crop';

  /// Photo by Arto Suraj (unsplash.com/photos/OsGg5pDBM9Y).
  static const String bridal11 =
      'https://images.unsplash.com/photo-1722952908681-944d47e45853?w=800&q=80&auto=format&fit=crop';

  /// Photo by Morni Saree (unsplash.com/photos/unFmQCqV8Ow).
  static const String bridal12 =
      'https://images.unsplash.com/photo-1767955694884-d4bf352c23c2?w=800&q=80&auto=format&fit=crop';

  // ── Explore by style (dress & garment only on mannequin, no human models) ──
  /// Red bridal lehenga dress displayed on wooden mannequin.
  static const String styleBridal = 'assets/images/styles/style_bridal.jpg';

  /// Emerald green silk saree with gold zari border on boutique mannequin.
  static const String styleSarees = 'assets/images/styles/style_sarees.jpg';

  /// Rose gold & pink embroidered lehenga choli on boutique mannequin.
  static const String styleLehengas = 'assets/images/styles/style_lehengas.jpg';

  /// Crimson red designer saree blouse on vintage wooden dress form.
  static const String styleBlouses = 'assets/images/styles/style_blouses.jpg';

  /// Sage green Indo-Western fusion draped jacket dress on fashion mannequin.
  static const String styleIndoWestern =
      'assets/images/styles/style_indo_western.jpg';

  /// Golden evening gown dress with intricate embroidery on tailor dummy.
  static const String styleGowns = 'assets/images/styles/style_gowns.jpg';

  /// Coral peach bespoke designer dress on tailor dummy with measuring tape.
  static const String styleCustomDesign =
      'assets/images/styles/style_custom.jpg';

  // ── Explore collections (dress & garment only on mannequin, no human models) ─
  /// Crimson red bridal lehenga with heavy gold embroidery on tailor mannequin.
  static const String collectionBridal =
      'assets/images/collections/collection_bridal.jpg';

  /// Deep emerald green Kanjeevaram silk saree with gold zari on boutique dress form.
  static const String collectionSarees =
      'assets/images/collections/collection_sarees.jpg';

  /// Bespoke blush & peach designer couture gown on tailor dummy with measuring tape.
  static const String collectionCustomDesigns =
      'assets/images/collections/collection_custom.jpg';

  // ── Feed ──────────────────────────────────────────────────────────────
  /// Photo by Metin Ozer (unsplash.com/photos/fPmQNx7cf0E).
  static const String feedAtelier =
      'https://images.unsplash.com/photo-1771587775441-2780e225faa6?w=1000&q=80&auto=format&fit=crop';

  /// Photo by Dras Koli (unsplash.com/photos/CXIT2LBJmjI).
  static const String feedBridal =
      'https://images.unsplash.com/photo-1677691257005-9d69ab23f485?w=1000&q=80&auto=format&fit=crop';

  // ── Bookings ──────────────────────────────────────────────────────────
  /// Photo by Saree Ghar (unsplash.com/photos/-4YUHtrI6rQ).
  static const String booking1 =
      'https://images.unsplash.com/photo-1746372283841-dbb3838f9935?w=800&q=80&auto=format&fit=crop';

  /// Photo by Aman Malik (unsplash.com/photos/aXSyDSydIjU).
  static const String booking2 =
      'https://images.unsplash.com/photo-1740674570259-a47d713a2976?w=800&q=80&auto=format&fit=crop';

  /// Photo by Dras Koli (unsplash.com/photos/CXIT2LBJmjI).
  static const String booking3 =
      'https://images.unsplash.com/photo-1677691257005-9d69ab23f485?w=800&q=80&auto=format&fit=crop';

  /// Photo by Richard Williams (unsplash.com/photos/xLQEPpuonWY).
  static const String clientBooking1 =
      'https://images.unsplash.com/photo-1787220272461-2c53528c9349?w=400&q=80&auto=format&fit=crop';

  /// Photo by Dcps Chloe (unsplash.com/photos/oAPqMQhUfmA).
  static const String clientBooking2 =
      'https://images.unsplash.com/photo-1718871716580-117417d490f6?w=400&q=80&auto=format&fit=crop';

  /// Photo by Wang Yan (unsplash.com/photos/QY0qR938qL8).
  static const String clientBooking3 =
      'https://images.unsplash.com/photo-1551084804-4b60b3c10f9e?w=400&q=80&auto=format&fit=crop';

  /// Photo by Bulbul Ahmed (unsplash.com/photos/tjRs987fPfg).
  static const String clientBooking4 =
      'https://images.unsplash.com/photo-1610189012906-4c0aa9b9781e?w=400&q=80&auto=format&fit=crop';

  /// Photo by Bulbul Ahmed (unsplash.com/photos/MZtI8RnGGpM).
  static const String clientBooking5 =
      'https://images.unsplash.com/photo-1610189337543-1c5d8e64f574?w=400&q=80&auto=format&fit=crop';

  /// Photo by Bulbul Ahmed (unsplash.com/photos/oXm1bSl87WY).
  static const String clientBooking6 =
      'https://images.unsplash.com/photo-1610189026205-27510cfc52f8?w=400&q=80&auto=format&fit=crop';

  /// Photo by Bulbul Ahmed (unsplash.com/photos/SiQTqnp-qd8).
  static const String clientBooking7 =
      'https://images.unsplash.com/photo-1610030469668-8e9f641aaf27?w=400&q=80&auto=format&fit=crop';

  /// Photo by Shades By 43 (unsplash.com/photos/Rm9DL9DmGi4).
  static const String clientBooking8 =
      'https://images.unsplash.com/photo-1727430228383-aa1fb59db8bf?w=400&q=80&auto=format&fit=crop';

  /// Photo by Dhruv Vishwakarma (unsplash.com/photos/ZIScMboV_YY).
  static const String clientBooking9 =
      'https://images.unsplash.com/photo-1769275061721-bb6439d24ebc?w=400&q=80&auto=format&fit=crop';

  /// Photo by Dras Koli (unsplash.com/photos/so9uf7y3p5Y).
  static const String clientBooking10 =
      'https://images.unsplash.com/photo-1677691257363-eebd2abeafec?w=400&q=80&auto=format&fit=crop';

  // ── Reel videos (Pexels CDN, Pexels License: free to use) ───────────
  /// Bride in a red lehenga (pexels.com/video/29575338). 540×960 MP4.
  static const String videoBridalRedLehenga =
      'https://videos.pexels.com/video-files/29575338/12730361_540_960_30fps.mp4';

  /// First frame of [videoBridalRedLehenga], shown while it loads.
  static const String posterBridalRedLehenga =
      'https://images.pexels.com/videos/29575338/pexels-photo-29575338.jpeg?auto=compress&cs=tinysrgb&w=540';

  /// Bridal bangles close-up (pexels.com/video/35343982). 540×960 MP4.
  static const String videoBridalBangles =
      'https://videos.pexels.com/video-files/35343982/14975240_540_960_25fps.mp4';

  /// First frame of [videoBridalBangles], shown while it loads.
  static const String posterBridalBangles =
      'https://images.pexels.com/videos/35343982/pexels-photo-35343982.jpeg?auto=compress&cs=tinysrgb&w=540';

  /// Bride under a red veil (pexels.com/video/38190356). 540×960 MP4.
  static const String videoBridalVeil =
      'https://videos.pexels.com/video-files/38190356/16213082_540_960_60fps.mp4';

  /// First frame of [videoBridalVeil], shown while it loads.
  static const String posterBridalVeil =
      'https://images.pexels.com/videos/38190356/pexels-photo-38190356.jpeg?auto=compress&cs=tinysrgb&w=540';

  /// Bride adjusting her maang tikka (pexels.com/video/29575337). 540×960 MP4.
  static const String videoBridalGettingReady =
      'https://videos.pexels.com/video-files/29575337/12730377_540_960_30fps.mp4';

  /// First frame of [videoBridalGettingReady], shown while it loads.
  static const String posterBridalGettingReady =
      'https://images.pexels.com/videos/29575337/pexels-photo-29575337.jpeg?auto=compress&cs=tinysrgb&w=540';

  /// Bride in red and gold (pexels.com/video/29575339). 540×960 MP4.
  static const String videoBridalPortrait =
      'https://videos.pexels.com/video-files/29575339/12730385_540_960_30fps.mp4';

  /// First frame of [videoBridalPortrait], shown while it loads.
  static const String posterBridalPortrait =
      'https://images.pexels.com/videos/29575339/pexels-photo-29575339.jpeg?auto=compress&cs=tinysrgb&w=540';

  /// Woman in a silk saree (pexels.com/video/40080130). 540×960 MP4.
  static const String videoSilkSaree =
      'https://videos.pexels.com/video-files/40080130/17110093_540_960_30fps.mp4';

  /// First frame of [videoSilkSaree], shown while it loads.
  static const String posterSilkSaree =
      'https://images.pexels.com/videos/40080130/pexels-photo-40080130.jpeg?auto=compress&cs=tinysrgb&w=540';

  /// Bride with a nose ring (pexels.com/video/11544627). 540×960 MP4.
  static const String videoBridalNath =
      'https://videos.pexels.com/video-files/11544627/11544627-sd_540_960_25fps.mp4';

  /// First frame of [videoBridalNath], shown while it loads.
  static const String posterBridalNath =
      'https://images.pexels.com/videos/11544627/pexels-photo-11544627.jpeg?auto=compress&cs=tinysrgb&w=540';

  /// Bridal jewellery close-up (pexels.com/video/29575336). 540×960 MP4.
  static const String videoBridalJewellery =
      'https://videos.pexels.com/video-files/29575336/12730368_540_960_30fps.mp4';

  /// First frame of [videoBridalJewellery], shown while it loads.
  static const String posterBridalJewellery =
      'https://images.pexels.com/videos/29575336/pexels-photo-29575336.jpeg?auto=compress&cs=tinysrgb&w=540';

  /// Woman in a purple silk saree (pexels.com/video/38201169). 540×960 MP4.
  static const String videoPurpleSaree =
      'https://videos.pexels.com/video-files/38201169/16217335_540_960_29fps.mp4';

  /// First frame of [videoPurpleSaree], shown while it loads.
  static const String posterPurpleSaree =
      'https://images.pexels.com/videos/38201169/pexels-photo-38201169.jpeg?auto=compress&cs=tinysrgb&w=540';

  /// Bridal look in red (pexels.com/video/29575341). 540×960 MP4.
  static const String videoBridalLook =
      'https://videos.pexels.com/video-files/29575341/12730373_540_960_30fps.mp4';

  /// First frame of [videoBridalLook], shown while it loads.
  static const String posterBridalLook =
      'https://images.pexels.com/videos/29575341/pexels-photo-29575341.jpeg?auto=compress&cs=tinysrgb&w=540';

  /// Bridal close-up (pexels.com/video/29575335). 540×960 MP4.
  static const String videoBridalCloseUp =
      'https://videos.pexels.com/video-files/29575335/12730393_540_960_30fps.mp4';

  /// First frame of [videoBridalCloseUp], shown while it loads.
  static const String posterBridalCloseUp =
      'https://images.pexels.com/videos/29575335/pexels-photo-29575335.jpeg?auto=compress&cs=tinysrgb&w=540';
}
