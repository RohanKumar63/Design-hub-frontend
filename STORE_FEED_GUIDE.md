# Store discovery and feed: what the backend needs

**Problem (checked 2026-11-13, logged in as a real customer and a real designer):**
customers never see any designer store, not even one in their own city, and their
Feed is always empty. Designers can create stores, posts and reels, and those are
saved correctly. But the server has **no route that lists stores or builds a
feed**, so the app has nothing to show customers.

This guide lists what is missing and the exact requests and answers the app will
use. Field names below are what the app reads; send them as written. Everything
else about the API (auth, errors, the `/api` prefix) is in [BACKEND_GUIDE.md](BACKEND_GUIDE.md).

---

## 1. What exists today and what is missing

| What the customer needs | Route | Status |
|---|---|---|
| Home: stores near me / in my city | `GET /api/home?city=` | **404, missing** |
| List / search stores | `GET /api/stores?…` | **404, missing**; `GET /api/stores/nearby` (latitude, longitude, radiusKm, search) **works since 2026-11-14** and the app uses it |
| Open a store page | `GET /api/stores/{designerId}` | **Works since 2026-11-14** (basic fields + `personalInfo`, read by the app; still no `services` / `portfolio`) |
| Feed (For You / Following / Trending) | `GET /api/feed` | **404, missing** |
| Stores I follow | `GET /api/me/following` | **missing** |
| Save the studio location (city + map pin) | `PUT /api/designer/store/location` | **404, missing** |
| A store's posts and reels | `GET /api/stores/{designerId}/posts` | Works (login token needed) |
| Follow / unfollow | `PUT` / `DELETE /api/stores/{designerId}/follow` | Exists |
| Like a post | `PUT` / `DELETE /api/stores/{designerId}/posts/{postId}/like` | Exists |
| A store's follower count | `GET /api/stores/{designerId}/social` | Exists |

### Why "same location" never matches today

1. No route lists stores, so the app knows of no stores at all.
2. A store's location is saved only as free text in `basicInfo.studioAddress`
   (for example `"noida"`). There is no separate **city** field and no
   **latitude / longitude**, so the server cannot filter by city or distance.
3. The customer's location is the city in `GET /api/profile` → `profile.location`
   (for example `"Gorakhpur"`), or the city they pick in the app's location
   popup. It has to be compared with the store's city, and spelling must match:
   store and match city names case-insensitively, and treat
   "Bengaluru" = "Bangalore", "Gurugram" = "Gurgaon" and so on.

---

## 2. Rules for every route below

- **Only live stores:** designer approved and store setup completed. Never
  return pending, rejected, suspended or unfinished stores.
- **Never return** a designer's phone number, email, GST number or the
  admin-only fields from store setup. `basicInfo.phoneNumber` is admin-only.
- Customers call these with their login token (`Authorization: Bearer …`).
  Accept a designer's token too, since designers can browse.
- Picture and video URLs: send `url` as a path the app can load with the
  token (`/api/stores/{id}/…`), or a full public CDN URL.
- Empty result = `200` with an empty list, never `404`.
- Paging: `limit` (default 20, max 50) and a cursor `before` (the `nextBefore`
  value from the previous page, `null` on the last page), as `/posts` already does.

---

## 3. Store location (designer saves it)

`PUT /api/designer/store/location` (designer token)

```json
{
  "addressLine": "Shop 12, Sector 18 Market",
  "landmark": "Near Metro Gate 2",
  "area": "Sector 18",
  "city": "Noida",
  "pincode": "201301",
  "latitude": 28.5706,
  "longitude": 77.3218
}
```

- `GET /api/designer/store/location` returns the same object (`404` or all
  empty fields while it is not set).
- Also return `city`, `latitude` and `longitude` inside `GET /api/designer/store`
  (top level or in `location`): the app already reads them from there.
- Keep `basicInfo.studioAddress` as it is (the address customers read).
- The app's **Store Location** screen (My Profile → Store Location) already
  sends this body, with "Use my current location" filling the pin from GPS.
- Store setup sends it too, right after `POST /api/designer/setup/complete`,
  when the designer tapped "Use my current location" at sign-up or on Basic
  Info. So this route should accept the call as soon as the store exists.

### 3a. Sign-up details carried into store setup

The designer sign-up form asks for brand, category, mobile and address, and
can fill the address from GPS. After approval, store setup Basic Info starts
from these instead of asking again.

- **Today:** `GET /api/designer/setup/basic-info` returns only
  `basicInfo.businessName` and `basicInfo.category`. The app fills the
  mobile, address and pin from a copy it keeps on the same phone. A
  designer who signs up on one phone and sets up on another must type
  them again.
- **Done (2026-11-14):** `POST /api/auth/designer/register` stores
  `address`, `location` (the GPS place name) and `latitude` / `longitude`;
  the app sends them.
- **Wanted:** `GET /api/designer/setup/basic-info` returns them too, so store
  setup can start from them on any phone:

```json
{
  "setupRequired": true,
  "basicInfo": {
    "businessName": "Asha Studio",
    "category": "Bridal Wear",
    "phoneNumber": "+919876543210",
    "address": "Shop 14, Linking Road",
    "location": "Bandra West, Mumbai, Maharashtra 400050, India",
    "latitude": 19.0596,
    "longitude": 72.8295
  }
}
```

  The app already reads `phoneNumber` and `address` from this answer. Once
  `location` is there, the app will read the pin from the server too, so it
  works on any phone. Never send this to customers: it is the designer's own
  setup data.

---

## 4. Store list and search (Home, Search, Stores)

`GET /api/stores`

| Query | Meaning |
|---|---|
| `city` | The customer's browse city (case-insensitive, aliases as above). |
| `lat`, `lng` | The customer's GPS position, when they allow it. With these, sort by distance and fill `distanceKm`. |
| `q` | Search text: store name, category, tagline, collection titles. |
| `category` | One or more category ids (repeat the parameter). |
| `maxDistanceKm` | Only stores within this distance (needs `lat`/`lng`). |
| `minBudget`, `maxBudget` | Stores with a collection priced in this range (rupees). |
| `sort` | `nearby` (default; distance, else newest) or `rating`. |
| `limit`, `before` | Paging. |

Answer:

```json
{
  "stores": [
    {
      "id": "7",
      "name": "Rohan Couture",
      "category": "Bridal Wear",
      "city": "Noida",
      "area": "Sector 18",
      "tags": ["Bridal Wear", "Lehenga"],
      "rating": 4.6,
      "reviewCount": 12,
      "distanceKm": 3.4,
      "latitude": 28.5706,
      "longitude": 77.3218,
      "coverUrl": "/api/stores/7/banner",
      "logoUrl": "/api/stores/7/photo",
      "followerCount": 120,
      "isPromoted": false,
      "description": "Bridal and festive couture"
    }
  ],
  "nextBefore": null
}
```

- `distanceKm`: `0` or omitted when the customer sent no position.
- `rating` / `reviewCount`: `0` until reviews exist.
- `coverUrl` / `logoUrl`: the store banner and profile photo, or `null`.

### Home in one call (optional, recommended)

`GET /api/home?city=&lat=&lng=` can return everything Home shows, so the app
makes one call instead of several:

```json
{
  "heroSlides": [ … admin home slider … ],
  "styleCategories": [ … admin Explore by Style … ],
  "nearbyDesigners": [ …store cards as above, nearest / same city first, max 10… ],
  "topDesigners":    [ …best rated, max 10… ],
  "stores":          [ …more stores in the city, max 6… ]
}
```

Each list item has the same shape as a `stores[]` card above. The app already
reads this route (`ApiDiscoveryRepository`). Until it exists the app will build
Home from `GET /api/stores`.

---

## 5. Public store page

`GET /api/stores/{designerId}`

```json
{
  "store": {
    "id": "7",
    "basicInfo": {
      "businessName": "Rohan Couture",
      "category": "Bridal Wear",
      "tagline": "Bridal and festive couture",
      "yearsOfExperience": 5,
      "studioAddress": "Shop 12, Sector 18 Market, Noida"
    },
    "city": "Noida",
    "latitude": 28.5706,
    "longitude": 77.3218,
    "bio": "About the designer…",
    "profilePhotoUrl": "/api/stores/7/photo",
    "bannerUrl": "/api/stores/7/banner",
    "isVerified": true,
    "rating": 0,
    "reviewCount": 0,
    "postsCount": 2,
    "reelsCount": 1,
    "followerCount": 120,
    "isFollowing": false,
    "socialLinks": {
      "instagramUrl": "", "facebookUrl": "", "pinterestUrl": "",
      "youtubeUrl": "", "website": ""
    },
    "collections": [
      {
        "id": "9",
        "title": "Bridal Lehenga",
        "description": "Zardozi work",
        "price": "45000.00",
        "deliveryTime": "15-20 days",
        "images": [ { "imageId": "a.webp", "url": "/api/stores/7/collections/9/images/a.webp" } ]
      }
    ],
    "portfolio": [
      {
        "id": "3",
        "category": "Bridal",
        "images": [ { "imageId": "p1.webp", "url": "/api/stores/7/portfolio/3/images/p1.webp" } ]
      }
    ]
  }
}
```

- Only active collections. `404` when the store does not exist or is not live.
- `postsCount` counts picture posts only; video posts are `reelsCount`.
- The app already parses this shape (`ApiDesignerRepository._publicStore`).

---

## 6. Feed

`GET /api/feed?filter=forYou|following|trending&tag=&limit=&before=`

| `filter` | Content |
|---|---|
| `forYou` (default) | Posts and reels from live stores: same city / nearby first, then newest. |
| `following` | Only stores the customer follows, newest first. |
| `trending` | Most liked in the last 7 days. |
| `tag` (optional) | Only posts with this hashtag (Bridal, Festive, Casual chips). |

Answer:

```json
{
  "posts": [
    {
      "id": "2",
      "designerId": "7",
      "designer": {
        "id": "7",
        "name": "Rohan Couture",
        "handle": "rohancouture",
        "logoUrl": "/api/stores/7/photo",
        "isVerified": true
      },
      "caption": "New bridal drop",
      "hashtags": ["bridal"],
      "createdAt": "2026-11-12T19:00:00.000Z",
      "images": [ { "imageId": "a.webp", "url": "/api/stores/7/posts/2/images/a.webp" } ],
      "videos": [],
      "likeCount": 4,
      "likedByMe": false,
      "savedByMe": false
    }
  ],
  "following": [
    { "id": "7", "handle": "rohancouture", "logoUrl": "/api/stores/7/photo" }
  ],
  "nextBefore": "2026-11-12T18:00:00.000Z"
}
```

- Post items have the same shape as `GET /api/stores/{id}/posts` already
  returns, plus the `designer` block.
- A post with `videos` is a reel. The same route with `type=reel` gives the
  Reels tab (`GET /api/feed?type=reel`).
- `following`: the stores the customer follows (the avatar row at the top of
  the Feed). Can also come from `GET /api/me/following`.

## 7. Following

`GET /api/me/following` → `{ "stores": [ { "id": "7", "handle": "rohancouture", "name": "Rohan Couture", "logoUrl": "…" } ] }`

Follow and unfollow already exist (`PUT` / `DELETE /api/stores/{id}/follow`).
Make both idempotent: following twice is not an error.

---

## 8. What the app will do (after the routes exist)

| App part | Reads |
|---|---|
| Home: Designers Near You, Top Designers, Stores | `GET /api/home` (or `GET /api/stores?city=&lat=&lng=`) |
| Search and filters, search results | `GET /api/stores?q=&category=&…` |
| Store page (customer) | `GET /api/stores/{id}` + `/posts` + `/social` |
| Feed page, Reels tab | `GET /api/feed` |
| Follow button, Following filter | `PUT` / `DELETE /api/stores/{id}/follow`, `GET /api/me/following` |
| Designer: Store Location | `GET` / `PUT /api/designer/store/location` |

Every part keeps the app's rule: a missing route or no data shows an empty
state, **never sample data**.

## 9. How to check it is done

Use one test customer and one live test designer in the **same city**:

1. Designer: My Profile → Store Location → "Use my current location" → Save.
   `GET /api/designer/store` now shows `city`, `latitude`, `longitude`.
2. `GET /api/stores?city=<that city>` as the customer lists the store;
   another city does not.
3. `GET /api/stores?lat=…&lng=…` lists it with a `distanceKm`.
4. `GET /api/stores/{id}` opens it, with no phone, email or GST in the answer.
5. Designer creates a post. `GET /api/feed` as the customer shows it first.
6. Customer follows the store. `GET /api/feed?filter=following` shows only
   that store's posts, and `GET /api/me/following` lists it.
7. A pending (not approved) designer's store appears in none of these.
