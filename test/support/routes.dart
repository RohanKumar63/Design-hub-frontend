/// Every page of the app, for the sweep, contrast and golden tests.
library;

const storeSlug = 'aarna-couture';

/// Pages anyone can open.
const publicRoutes = [
  '/',
  '/role',
  '/login',
  '/signup',
  '/forgot-password',
  '/designer/login',
  '/designer/signup',
  '/designer/verification',
  '/designer/store-setup/basic-info',
  '/designer/account-deleted',
  '/legal/terms',
  '/legal/privacy',
];

/// Customer pages.
const userRoutes = [
  '/home',
  '/home/search',
  '/home/search/results',
  '/home/location',
  '/home/designer/$storeSlug',
  '/home/designer/$storeSlug?tab=reels',
  '/home/designer/$storeSlug/services',
  '/feed',
  '/reels',
  '/bookings',
  '/bookings/upcoming',
  '/bookings/past',
  '/profile',
  '/profile/wishlist',
  '/notifications',
  '/home/styles',
  '/profile/coins',
  '/profile/coins/my-coupons',
  '/profile/coins/designer/aarna-couture',
  '/profile/coins/coupon/aarna-couture-c15',
  '/profile/edit',
  '/profile/location',
  '/profile/help',
  '/profile/notifications',
  '/profile/account',
  '/profile/account/password',
  '/profile/account/activity',
  '/profile/account/privacy',
  '/bookings/b1',
  '/bookings/b3',
  '/feed/following',
  '/home/search/results/map',
  '/book/$storeSlug',
  '/portfolio/$storeSlug',
  '/store/$storeSlug/posts',
  '/store/$storeSlug/reels',
];

/// Designer pages.
const designerRoutes = [
  '/designer/home',
  '/designer/home/notifications',
  '/designer/bookings',
  '/designer/bookings/db1',
  '/designer/bookings/calendar',
  '/designer/bookings/calendar/unavailable',
  '/designer/services',
  '/designer/service/new',
  '/designer/portfolio',
  '/designer/portfolio-category/new',
  '/designer/profile',
  '/designer/profile/edit',
  '/designer/profile/availability',
  '/designer/profile/calendar',
  '/designer/profile/notifications',
  '/designer/profile/password',
  '/designer/profile/delete',
  '/designer/profile/delete/deactivate',
  '/designer/profile/location',
  '/designer/profile/about',
  '/designer/profile/skills',
  '/designer/home/analytics',
  '/designer/home/reviews',
  '/designer/home/coupons',
  '/designer/home/coupons/new',
  '/designer/home/coupons/aarna-couture-c20',
  '/designer/home/insights/reel/aarna-couture-r-a',
  '/designer/bookings/client/Priya%20Sharma',
  '/designer/profile/support',
  '/designer/profile/support/faqs',
  '/designer/store',
  '/designer/my-reels',
  '/designer/reels',
  '/designer/content/post/new',
  '/designer/content/reel/new',
];

/// Sign-in screens checked in landscape and for accessibility.
const mainSignedOutRoutes = ['/', '/login', '/signup'];

/// Main signed-in screens checked in landscape and for accessibility.
const mainRoutes = [
  '/home',
  '/home/search',
  '/home/designer/$storeSlug',
  '/book/$storeSlug',
  '/bookings',
  '/profile',
  '/feed',
  '/designer/home',
  '/designer/bookings',
  '/designer/services',
  '/designer/portfolio',
  '/designer/profile',
  '/designer/service/new',
];
