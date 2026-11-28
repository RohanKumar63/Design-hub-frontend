# Aarna Couture — Frontend Demo Data Reference

Complete snapshot of all demo data for **Aarna Couture** (`aarna-couture`) extracted from the Flutter frontend mock repositories (`lib/core/mock/` and `lib/features/designer/`).

---

## 1. Designer Account & Login Credentials

Source: `lib/core/mock/mock_accounts.dart`

| Field | Value |
|---|---|
| **User ID** | `designer-aarna` |
| **Designer / Store ID** | `aarna-couture` (`MockBackend.signedInDesignerId`) |
| **Role** | `UserRole.designer` |
| **Full Name** | `Aarna Singh` |
| **Email (Approved)** | `designer@flaunze.test` |
| **Email (Under Review)** | `pending@flaunze.test` |
| **Password** | `Designer@1234` |
| **City** | `Bangalore` |
| **Phone** | `+91 98765 43210` |
| **Avatar Asset** | `assets/images/aarna_designer_portrait.jpg` |

---

## 2. Store Profile, Location & Metrics

Source: `lib/core/mock/mock_backend.dart`

| Field | Value |
|---|---|
| **ID** | `aarna-couture` |
| **Store Name** | `Aarna Couture` |
| **Handle** | `@aarna.couture` (`aarna.couture`) |
| **Tagline** | `Premium Bridal & Festive Wear` |
| **Bio** | `Bridal, festive and contemporary wear designed for your special moments.` |
| **Categories** | `Bridal Wear`, `Custom Design`, `Festive Wear` |
| **Tags** | `Bridal`, `Lehenga`, `Custom Design` |
| **City** | `Bangalore, India` |
| **Area** | `Indiranagar, Bangalore` |
| **Address** | `12th Main Road, Indiranagar, Bangalore - 560038` |
| **Coordinates** | `12.9784, 77.6408` |
| **Fallback Distance / Drive** | `1.2 km` / `5 min` |
| **Opening Hours** | `10:00` – `20:00` (10 AM – 8 PM) |
| **Rating / Reviews** | `4.8` (`120` reviews) |
| **Followers** | `12,500` (`12500`) |
| **Verified** | `true` |
| **Promoted** | `true` |
| **Assistant Phone** | `+91 98450 22110` |

### Social Links
| Platform | URL |
|---|---|
| **YouTube** | `https://youtube.com/@aarnacouture` |
| **Pinterest** | `https://pinterest.com/aarnacouture` |

---

## 3. Store Photos & Brand Media

Source: `lib/core/mock/mock_media.dart` & `lib/core/mock/mock_backend.dart`

| Usage | Value |
|---|---|
| **Store Avatar / Portrait** | `assets/images/aarna_designer_portrait.jpg` |
| **Store Cover** | `assets/images/aarna_store_banner.jpg` |
| **Store Banner** | `assets/images/aarna_store_banner.jpg` |
| **Alternate Storefront URL (`aarnaStorefront`)** | `https://images.unsplash.com/photo-1783188223242-07c15cabbf18?w=1200&q=80&auto=format&fit=crop` |
| **Alternate Owner Avatar URL (`aarnaOwnerAvatar`)** | `https://images.unsplash.com/photo-1619002117199-47c7f0427d21?w=256&q=80&auto=format&fit=crop` |
| **Promo Banner (`promoUrl` / `aarnaPromo`)** | `https://images.unsplash.com/photo-1724856604254-f7cf4e9c8f72?w=1200&q=80&auto=format&fit=crop` |

---

## 4. Founder / Designer Profile ("About the Designer")

Source: `lib/core/mock/mock_backend.dart` (`owners['aarna-couture']`)

| Field | Value |
|---|---|
| **Name** | `Aarna Singh` |
| **Role** | `Founder & Lead Designer` |
| **Photo** | `assets/images/aarna_designer_portrait.jpg` |
| **Highlights** | `NIFT Alumna`, `140+ Brides Styled` |
| **Experience** | `8 years` |
| **Languages** | `English`, `Hindi`, `Kannada` |
| **Skills** | `Zardozi`, `Hand embroidery`, `Draping` |
| **Specializations** | `Bridal Wear`, `Custom Design`, `Festive Wear` (from store categories) |
| **About** | `Aarna Couture is led by Aarna, a passionate fashion designer with a vision to create timeless ethnic wear that blends tradition with modern elegance.` |

---

## 5. Services

Source: `lib/core/mock/mock_backend.dart` (`services` + `serviceDetails` templates)

### 5.1 Bridal Lehenga (`aarna-s1`)
- **Category / Badge:** `Bridal`
- **Price Range:** `₹15,000` – `₹24,000`
- **Turnaround:** `7 days`
- **Status:** `active`
- **Icon Key:** `bridal`
- **Description:** `Exquisite bridal wear for your special day. Customized designs with premium fabrics.`
- **About:** `Make your big day unforgettable with our custom-designed bridal lehengas. From traditional to contemporary styles, our expert designers create exquisite outfits that reflect your unique personality and make you feel truly special.`
- **Primary Image:** `https://images.unsplash.com/photo-1737514996852-e5c32a8d5987?w=800&q=80&auto=format&fit=crop`
- **Gallery Photos (`photoUrls`):**
  1. `https://images.unsplash.com/photo-1724856604254-f7cf4e9c8f72?w=800&q=80&auto=format&fit=crop`
  2. `https://images.unsplash.com/photo-1762201698238-bf412e297016?w=800&q=80&auto=format&fit=crop`
  3. `https://images.unsplash.com/photo-1662714802102-9825504458ca?w=800&q=80&auto=format&fit=crop`
  4. `https://images.unsplash.com/photo-1610173827043-9db50e0d8ef9?w=800&q=80&auto=format&fit=crop`
  5. `https://images.unsplash.com/photo-1602210901882-071c6b9e239d?w=800&q=80&auto=format&fit=crop`
  6. `https://images.unsplash.com/photo-1737514996852-e5c32a8d5987?w=800&q=80&auto=format&fit=crop`

### 5.2 Custom Saree (`aarna-s2`)
- **Category / Badge:** `Handloom`
- **Price Range:** `₹8,000` – `₹13,000`
- **Turnaround:** `5 days`
- **Status:** `active`
- **Icon Key:** `saree`
- **Description:** `Tailored sarees for your unique style. Wide range of fabrics and designs.`
- **About:** `Choose from silks, organzas and handlooms, then make it yours with custom borders, embroidery and a matching blouse.`
- **Primary Image:** `https://images.unsplash.com/photo-1679006831648-7c9ea12e5807?w=800&q=80&auto=format&fit=crop`
- **Gallery Photos (`photoUrls`):**
  1. `https://images.unsplash.com/photo-1679006831648-7c9ea12e5807?w=800&q=80&auto=format&fit=crop`
  2. `https://images.unsplash.com/photo-1641699862936-be9f49b1c38d?w=800&q=80&auto=format&fit=crop`
  3. `https://images.unsplash.com/photo-1697347811496-c57e2ddc0b94?w=800&q=80&auto=format&fit=crop`

### 5.3 Blouse Design (`aarna-s3`)
- **Category / Badge:** `Festive`
- **Price Range:** `₹3,000` – `₹5,000`
- **Turnaround:** `3 days`
- **Status:** `active`
- **Icon Key:** `blouse`
- **Description:** `Elegant blouse designs to complete your look. Custom fittings available.`
- **About:** `From classic cuts to statement backs, every blouse is drafted to your measurements and finished with hand embroidery, so it fits perfectly and pairs with your saree or lehenga.`
- **Primary Image:** `https://images.unsplash.com/photo-1724856604403-60304b28906c?w=800&q=80&auto=format&fit=crop`
- **Gallery Photos (`photoUrls`):**
  1. `https://images.unsplash.com/photo-1724856604403-60304b28906c?w=800&q=80&auto=format&fit=crop`
  2. `https://images.unsplash.com/photo-1578353022142-09264fd64295?w=800&q=80&auto=format&fit=crop`
  3. `https://images.unsplash.com/photo-1610030469983-98e550d6193c?w=800&q=80&auto=format&fit=crop`

### 5.4 Sherwani (Men’s Wear) (`aarna-s5`)
- **Category / Badge:** *(none)*
- **Price Range:** `₹18,000` – `₹29,000`
- **Turnaround:** `7 days`
- **Status:** `active`
- **Icon Key:** `menswear`
- **Description:** `Royal attire for your special moments. Custom designs and fittings.`
- **About:** `Tailored menswear with fine fabrics and hand-finished details. We take your measurements, help you pick the fabric and fit you until it is just right.`
- **Primary Image:** `https://images.unsplash.com/photo-1729347917808-e3e35a462fec?w=800&q=80&auto=format&fit=crop`
- **Gallery Photos (`photoUrls`):**
  1. `https://images.unsplash.com/photo-1729347917808-e3e35a462fec?w=800&q=80&auto=format&fit=crop`
  2. `https://images.unsplash.com/photo-1727430228383-aa1fb59db8bf?w=800&q=80&auto=format&fit=crop`

### 5.5 Fabric Selection (`aarna-s6`)
- **Category / Badge:** *(none)*
- **Price Range:** `₹5,000` – `₹8,000`
- **Turnaround:** `3 days`
- **Status:** `active`
- **Icon Key:** `fabric`
- **Description:** `Premium fabrics for premium outfits. Get expert guidance on fabric and material.`
- **About:** `Not sure which fabric suits your design? Sit with our team, feel the materials and get advice on drape, colour and care before your outfit is made.`
- **Primary Image:** `https://images.unsplash.com/photo-1705248382842-e5c7fddde756?w=800&q=80&auto=format&fit=crop`
- **Gallery Photos (`photoUrls`):**
  1. `https://images.unsplash.com/photo-1705248382842-e5c7fddde756?w=800&q=80&auto=format&fit=crop`
  2. `https://images.unsplash.com/photo-1668371679302-a8ec781e876e?w=800&q=80&auto=format&fit=crop`

---

## 6. Portfolio Collections

Source: `lib/core/mock/mock_backend.dart` (`collections`)

### 6.1 Bridal (`bridal` — 12 photos)
1. `https://images.unsplash.com/photo-1762201698238-bf412e297016?w=800&q=80&auto=format&fit=crop`
2. `https://images.unsplash.com/photo-1662714802102-9825504458ca?w=800&q=80&auto=format&fit=crop`
3. `https://images.unsplash.com/photo-1610173827043-9db50e0d8ef9?w=800&q=80&auto=format&fit=crop`
4. `https://images.unsplash.com/photo-1602210901882-071c6b9e239d?w=800&q=80&auto=format&fit=crop`
5. `https://images.unsplash.com/photo-1601571103477-e477a2a61d05?w=800&q=80&auto=format&fit=crop`
6. `https://images.unsplash.com/photo-1601571115502-83ca3095735b?w=800&q=80&auto=format&fit=crop`
7. `https://images.unsplash.com/photo-1722952934708-749c22eb2e58?w=800&q=80&auto=format&fit=crop`
8. `https://images.unsplash.com/photo-1722953544597-57a8ba8eed44?w=800&q=80&auto=format&fit=crop`
9. `https://images.unsplash.com/photo-1621801306185-8c0ccf9c8eb8?w=800&q=80&auto=format&fit=crop`
10. `https://images.unsplash.com/photo-1630526720753-aa4e71acf67d?w=800&q=80&auto=format&fit=crop`
11. `https://images.unsplash.com/photo-1722952908681-944d47e45853?w=800&q=80&auto=format&fit=crop`
12. `https://images.unsplash.com/photo-1767955694884-d4bf352c23c2?w=800&q=80&auto=format&fit=crop`

### 6.2 Saree (`saree` — 2 photos)
1. `https://images.unsplash.com/photo-1641699862936-be9f49b1c38d?w=800&q=80&auto=format&fit=crop`
2. `https://images.unsplash.com/photo-1697347811496-c57e2ddc0b94?w=800&q=80&auto=format&fit=crop`

### 6.3 Festive Wear (`festive` — 2 photos)
1. `https://images.unsplash.com/photo-1574847872646-abff244bbd87?w=800&q=80&auto=format&fit=crop`
2. `https://images.unsplash.com/photo-1729146768775-3662af38016e?w=800&q=80&auto=format&fit=crop`

### 6.4 Custom Design (`custom` — 2 photos)
1. `https://images.unsplash.com/photo-1633655442356-ab2dbc69c772?w=800&q=80&auto=format&fit=crop`
2. `https://images.unsplash.com/photo-1783188223691-8a233ee51cd8?w=800&q=80&auto=format&fit=crop`

### 6.5 Blouse Designs (`blouse` — 2 photos)
1. `https://images.unsplash.com/photo-1610030469983-98e550d6193c?w=800&q=80&auto=format&fit=crop`
2. `https://images.unsplash.com/photo-1578353022142-09264fd64295?w=800&q=80&auto=format&fit=crop`

---

## 7. Posts (9 Total: 1 Featured + 8 Archive)

Source: `lib/core/mock/mock_backend.dart` (`posts`, aspect ratio `4:5`, `audience: public`)

1. **`aarna-p1` — The Royal Red Edit** *(3 hours ago · 2,100 likes)*
   - **Caption:** `Our new bridal lehengas, hand-embroidered in zari.`
   - **Tags:** `Bridal`, `Lehenga`
   - **Photos:**
     - `https://images.unsplash.com/photo-1762201698238-bf412e297016?w=800&q=80&auto=format&fit=crop`
     - `https://images.unsplash.com/photo-1662714802102-9825504458ca?w=800&q=80&auto=format&fit=crop`
     - `https://images.unsplash.com/photo-1610173827043-9db50e0d8ef9?w=800&q=80&auto=format&fit=crop`

2. **`aarna-couture-a0` — Custom Fit** *(30 hours ago · 2,045 likes)*
   - **Caption:** `Made to your measurements.`
   - **Tags:** `Custom Design`
   - **Photos:**
     - `https://images.unsplash.com/photo-1601432093209-8af1fd74b054?w=800&q=80&auto=format&fit=crop`
     - `https://images.unsplash.com/photo-1610030469983-98e550d6193c?w=800&q=80&auto=format&fit=crop`

3. **`aarna-couture-a1` — Blouse Stories** *(56 hours ago · 1,480 likes)*
   - **Caption:** `Details that finish the look.`
   - **Tags:** `Blouse`, `Festive`
   - **Photos:**
     - `https://images.unsplash.com/photo-1729146768775-3662af38016e?w=800&q=80&auto=format&fit=crop`

4. **`aarna-couture-a2` — Reception Ready** *(82 hours ago · 915 likes)*
   - **Caption:** `Evening looks with quiet sparkle.`
   - **Tags:** `Bridal`, `Gown`
   - **Photos:**
     - `https://images.unsplash.com/photo-1722952908681-944d47e45853?w=800&q=80&auto=format&fit=crop`
     - `https://images.unsplash.com/photo-1727430228383-aa1fb59db8bf?w=800&q=80&auto=format&fit=crop`

5. **`aarna-couture-a3` — Bridal Edit** *(108 hours ago · 350 likes)*
   - **Caption:** `Hand-finished for the big day.`
   - **Tags:** `Bridal`, `Lehenga`
   - **Photos:**
     - `https://images.unsplash.com/photo-1762201698238-bf412e297016?w=800&q=80&auto=format&fit=crop`

6. **`aarna-couture-a4` — Festive Drape** *(134 hours ago · 1,685 likes)*
   - **Caption:** `Colour and shine for the season.`
   - **Tags:** `Festive`, `Saree`
   - **Photos:**
     - `https://images.unsplash.com/photo-1602210901882-071c6b9e239d?w=800&q=80&auto=format&fit=crop`
     - `https://images.unsplash.com/photo-1601571103477-e477a2a61d05?w=800&q=80&auto=format&fit=crop`

7. **`aarna-couture-a5` — Everyday Ease** *(160 hours ago · 1,120 likes)*
   - **Caption:** `Light fabrics, easy silhouettes.`
   - **Tags:** `Casual`
   - **Photos:**
     - `https://images.unsplash.com/photo-1722952934708-749c22eb2e58?w=800&q=80&auto=format&fit=crop`

8. **`aarna-couture-a6` — Custom Fit** *(186 hours ago · 555 likes)*
   - **Caption:** `Made to your measurements.`
   - **Tags:** `Custom Design`
   - **Photos:**
     - `https://images.unsplash.com/photo-1630526720753-aa4e71acf67d?w=800&q=80&auto=format&fit=crop`
     - `https://images.unsplash.com/photo-1722952908681-944d47e45853?w=800&q=80&auto=format&fit=crop`

9. **`aarna-couture-a7` — Blouse Stories** *(212 hours ago · 1,890 likes)*
   - **Caption:** `Details that finish the look.`
   - **Tags:** `Blouse`, `Festive`
   - **Photos:**
     - `https://images.unsplash.com/photo-1641699862936-be9f49b1c38d?w=800&q=80&auto=format&fit=crop`

---

## 8. Reels (9 Total)

Source: `lib/core/mock/mock_backend.dart` (`_reels('aarna-couture', 0, 9)`) and `lib/core/mock/mock_media.dart`

1. **`aarna-couture-r-a` — A bridal look for forever**
   - **Tag:** `Bridal` | **Views:** `12,400` | **Likes:** `2,400` | **Duration:** `29s` | **Days ago:** `1`
   - **Caption:** `Timeless bridal elegance ❤️`
   - **Hashtags:** `BridalWear`, `Lehenga`, `IndianWear`
   - **Poster / Thumbnail:** `https://images.pexels.com/videos/29575338/pexels-photo-29575338.jpeg?auto=compress&cs=tinysrgb&w=540`
   - **Video (MP4):** `https://videos.pexels.com/video-files/29575338/12730361_540_960_30fps.mp4`

2. **`aarna-couture-r-b` — Crafted with care**
   - **Tag:** `Behind the Scenes` | **Views:** `8,700` | **Likes:** `1,300` | **Duration:** `39s` | **Days ago:** `3`
   - **Caption:** `Every stitch, crafted with care ✨`
   - **Hashtags:** `Handcrafted`, `BehindTheScenes`
   - **Poster / Thumbnail:** `https://images.pexels.com/videos/35343982/pexels-photo-35343982.jpeg?auto=compress&cs=tinysrgb&w=540`
   - **Video (MP4):** `https://videos.pexels.com/video-files/35343982/14975240_540_960_25fps.mp4`

3. **`aarna-couture-r-c` — Real Brides Real Stories**
   - **Tag:** `Client Stories` | **Views:** `24,100` | **Likes:** `5,200` | **Duration:** `36s` | **Days ago:** `5`
   - **Caption:** `Real brides, real stories 💍`
   - **Hashtags:** `RealBride`, `ClientStories`, `BridalWear`
   - **Poster / Thumbnail:** `https://images.pexels.com/videos/38190356/pexels-photo-38190356.jpeg?auto=compress&cs=tinysrgb&w=540`
   - **Video (MP4):** `https://videos.pexels.com/video-files/38190356/16213082_540_960_60fps.mp4`

4. **`aarna-couture-r-d` — Behind the Scenes**
   - **Tag:** `Behind the Scenes` | **Views:** `6,300` | **Likes:** `890` | **Duration:** `45s` | **Days ago:** `7`
   - **Caption:** `A day inside our atelier`
   - **Hashtags:** `Atelier`, `BehindTheScenes`
   - **Poster / Thumbnail:** `https://images.pexels.com/videos/29575337/pexels-photo-29575337.jpeg?auto=compress&cs=tinysrgb&w=540`
   - **Video (MP4):** `https://videos.pexels.com/video-files/29575337/12730377_540_960_30fps.mp4`

5. **`aarna-couture-r-e` — New Collection Alert**
   - **Tag:** `Bridal` | **Views:** `18,900` | **Likes:** `3,600` | **Duration:** `48s` | **Days ago:** `9`
   - **Caption:** `Our new bridal collection is here 🌸`
   - **Hashtags:** `NewCollection`, `BridalWear`, `Couture`
   - **Poster / Thumbnail:** `https://images.pexels.com/videos/29575339/pexels-photo-29575339.jpeg?auto=compress&cs=tinysrgb&w=540`
   - **Video (MP4):** `https://videos.pexels.com/video-files/29575339/12730385_540_960_30fps.mp4`

6. **`aarna-couture-r-f` — Saree Elegance Never Fades**
   - **Tag:** `Saree` | **Views:** `11,200` | **Likes:** `1,900` | **Duration:** `37s` | **Days ago:** `11`
   - **Caption:** `Saree elegance never fades`
   - **Hashtags:** `Saree`, `Handloom`, `IndianWear`
   - **Poster / Thumbnail:** `https://images.pexels.com/videos/40080130/pexels-photo-40080130.jpeg?auto=compress&cs=tinysrgb&w=540`
   - **Video (MP4):** `https://videos.pexels.com/video-files/40080130/17110093_540_960_30fps.mp4`

7. **`aarna-couture-r-g` — Traditional look**
   - **Tag:** `Bridal` | **Views:** `9,100` | **Likes:** `1,500` | **Duration:** `37s` | **Days ago:** `13`
   - **Caption:** `Rooted in tradition, made for you`
   - **Hashtags:** `Traditional`, `BridalWear`
   - **Poster / Thumbnail:** `https://images.pexels.com/videos/11544627/pexels-photo-11544627.jpeg?auto=compress&cs=tinysrgb&w=540`
   - **Video (MP4):** `https://videos.pexels.com/video-files/11544627/11544627-sd_540_960_25fps.mp4`

8. **`aarna-couture-r-h` — From Sketch to Reality**
   - **Tag:** `Behind the Scenes` | **Views:** `7,400` | **Likes:** `1,100` | **Duration:** `46s` | **Days ago:** `15`
   - **Caption:** `From sketch to reality ✏️`
   - **Hashtags:** `DesignProcess`, `CustomDesign`
   - **Poster / Thumbnail:** `https://images.pexels.com/videos/29575336/pexels-photo-29575336.jpeg?auto=compress&cs=tinysrgb&w=540`
   - **Video (MP4):** `https://videos.pexels.com/video-files/29575336/12730368_540_960_30fps.mp4`

9. **`aarna-couture-r-i` — Traditional Meets Modern**
   - **Tag:** `Saree` | **Views:** `5,600` | **Likes:** `760` | **Duration:** `47s` | **Days ago:** `17`
   - **Caption:** `Where traditional meets modern`
   - **Hashtags:** `Saree`, `ModernIndian`
   - **Poster / Thumbnail:** `https://images.pexels.com/videos/38201169/pexels-photo-38201169.jpeg?auto=compress&cs=tinysrgb&w=540`
   - **Video (MP4):** `https://videos.pexels.com/video-files/38201169/16217335_540_960_29fps.mp4`

*Dashboard total reel views for Aarna Couture: `103,700` across `9` reels.*

---

## 9. Coupons, Coins & Sample Redemptions

Source: `lib/core/mock/mock_coupon_offers.dart` & `lib/features/user/rewards/data/mock_wallet_repository.dart`

### Store Coupon Offers
| Offer ID | Code | Discount | Min Order | Coin Cost | Validity | Unlocked / Redeemed |
|---|---|---|---|---|---|---|
| `aarna-couture-c10` | `AARNA10` | `10% OFF` | `₹2,999` | `50` coins | `+30 days` | `18` unlocked / `7` redeemed |
| `aarna-couture-c15` | `AARNA15` | `15% OFF` | `₹4,999` | `80` coins | `+45 days` | `11` unlocked / `4` redeemed |
| `aarna-couture-c20` | `AARNA20` | `20% OFF` | `₹7,999` | `120` coins | `+60 days` | `6` unlocked / `2` redeemed |

### Seeded Customer Wallet & Redemptions
- **Seeded Coins held by test customer for Aarna Couture:** `120` coins
- **Seeded Redemptions:**
  - `You` (`me`): `AARNA10` (active, unlocked 2 days ago, body `K7QMX4P`)
  - `Priya Sharma`: `AARNA20` (ready to redeem, unlocked 1 day ago, body `H4WN8ZE`)
  - `Ananya Iyer`: `AARNA15` (used 2 days ago, bill `₹5,400`, body `P3DV6KS`)
  - `Meera Kapoor`: `AARNA10` (used 1 day ago, bill `₹3,500`, body `B8XJ5GT`)

---

## 10. Availability Schedule

Source: `lib/core/mock/mock_backend.dart` (`schedules['aarna-couture']`)

- **Accepting Bookings:** `true`
- **Advance Notice:** `12 hours`
- **Urgent Bookings:** `true`
- **Open Days & Slots:**
  - **Mon–Fri (Days 1–5):** `09:00–13:00` (capacity `3`) and `14:00–18:00` (capacity `2`)
  - **Saturday (Day 6):** `09:00–13:00` (capacity `4`)
  - **Sunday (Day 7):** Closed (`[]`)

---

## 11. Sample Bookings & Reviews (Designer Dashboard Fixtures)

Source: `lib/features/designer/bookings/data/mock_designer_booking_repository.dart` & `lib/features/designer/reviews/data/mock_designer_reviews_repository.dart`

### Sample Bookings (`10` total: `6` confirmed, `3` completed, `1` cancelled)
- **Confirmed (Upcoming):**
  - `db1` — Priya Sharma · `Bridal Lehenga Consultation` (Studio Visit, Returning Client, Wedding, 2 people)
  - `db2` — Neha Verma · `Saree Blouse Design` (Studio Visit, Festive, 1 person)
  - `db3` — Anjali Verma · `Custom Gown Design` (Online, Reception, 1 person)
  - `db4` — Sneha Kapoor · `Evening Gown Custom Design` (Studio Visit, Returning Client)
  - `db5` — Ananya Singh · `Bridal Blouse Fitting` (Studio Visit, Wedding, 3 people)
  - `db6` — Kavya Mehta · `Engagement Outfit Consultation` (Online, Engagement)
- **Completed (with generated Reviews):**
  - `db7` — Neha Singh · `Saree Styling Session` (5★ — *"Absolutely loved the fit and the detailing. Every stitch was perfect!"*)
  - `db9` — Sneha Patel · `Reception Outfit Consultation` (5★ — *"Very patient with my changes and delivered before the wedding."*)
  - `db10` — Riya Malhotra · `Bridal Lehenga Consultation` (4★ — *"Beautiful work, though the first fitting took a little longer."*)
- **Cancelled:**
  - `db8` — Kavya Tiwari · `Lehenga Fitting` (Studio Visit)
