import '../domain/legal.dart';

/// The Flaunze legal documents as approved by the business (Nov 2026):
/// Terms & Conditions and Privacy Policy, one set for customers and one for
/// designers. Bundled app content; the backend can serve newer versions at
/// `GET /legal/{slug}` (`terms`, `privacy`, `designer-terms`,
/// `designer-privacy`).
abstract final class LegalTexts {
  static final DateTime updatedAt = DateTime(2026, 11, 14);

  static LegalDocument of(LegalDoc doc) => LegalDocument(
    title: doc.title,
    updatedAt: updatedAt,
    sections: switch (doc) {
      LegalDoc.terms => customerTerms,
      LegalDoc.privacy => customerPrivacy,
      LegalDoc.designerTerms => designerTerms,
      LegalDoc.designerPrivacy => designerPrivacy,
    },
  );

  static const _contactBlock =
      'Grievance Officer: Sudhanshu Goenka\n'
      'Email: help@flaunze.com\n'
      'Phone: +91-9818645382\n'
      'Address: F 462 Lado Sarai, New Delhi 110030, India\n'
      'Website: https://flaunze.com\n'
      'Privacy Policy: https://flaunze.com/privacy-policy/\n'
      'Terms & Conditions: https://flaunze.com/terms-and-conditions/\n'
      'Support: https://flaunze.com/support';

  // ---------------------------------------------------------------------
  // Customers: Terms & Conditions
  // ---------------------------------------------------------------------
  static const customerTerms = <({String heading, String body})>[
    (
      heading: 'For Customers',
      body:
          'These Terms & Conditions apply to customers who use the Flaunze '
          'app to find designers and stores. Designers have their own Terms '
          '& Conditions.',
    ),
    (
      heading: 'Using the App',
      body:
          'The Flaunze app is a mobile app available for Android and iOS. '
          'This app is run by Flaunze at F 462 Lado Sarai, New Delhi 110030, '
          'India. By creating an account or using the app, you automatically '
          'agree to the terms below and our Privacy Policy. Please do not use '
          'the app if you do not agree with these terms.\n'
          '• You must be 18 years or older.\n'
          '• One account per person.\n'
          '• Keep your password secure. You take responsibility for '
          'everything that happens on your account. If you feel someone else '
          'is using your account please email help@flaunze.com.\n'
          '• Provide accurate information when signing up and keep it up to '
          'date.',
    ),
    (
      heading: 'What the App Does and Does Not Do',
      body:
          'The Flaunze app helps customers discover local designers and '
          'stores. The app does not do anything else.\n'
          '• We have no selling role and are not involved with the sale or '
          'service between a customer and a store.\n'
          '• There is no payment, delivery or chat functionality between '
          'users. Customers pay the store directly.\n'
          '• Any purchase or booking made by a customer is a direct deal '
          'between them and the store.\n'
          '• Designers provide their own listings, images, pricing, timings '
          'and availability. We cannot guarantee this information will be '
          'accurate or that the quality will be the same.',
    ),
    (
      heading: 'Do Not',
      body:
          '• Create fake accounts.\n'
          '• Post fake, paid-for or misleading reviews. Do not use bots or '
          'tools to like, follow or review.\n'
          '• Send spam, scrape or copy data. Do not hinder the app.\n'
          '• Harass, threaten or abuse others.\n'
          '• Post any illegal, adult, offensive, defamatory or misleading '
          'content, or anything that violates another person\'s rights.\n'
          '• Misuse coins, coupons, bookings or referrals.',
    ),
    (
      heading: 'Images, Videos, Reviews and Content',
      body:
          '• You own the images, videos, reviews or any other content you '
          'post.\n'
          '• You give us permission to display, resize and promote your '
          'content in the app and our marketing. This is free of charge, '
          'non-exclusive and global. This stops when you delete your content '
          'or account. Any copies will remain.\n'
          '• You confirm that you own the content you post and/or have the '
          'right to do so, and that it contains nothing illegal or '
          'rights-violating.\n'
          '• We reserve the right to remove content which violates these '
          'terms or the law.',
    ),
    (
      heading: 'Reporting Issues',
      body:
          'If you see any illegal content, fake reviews or someone violating '
          'our terms please email help@flaunze.com. You can also contact our '
          'Grievance Officer directly:\n'
          'Name: Sudhanshu Goenka\n'
          'Email: help@flaunze.com\n'
          'Phone: +91-9818645382\n'
          'We will acknowledge your complaint within 24 hours and aim to '
          'resolve it within 15 days. Upon being notified of any unlawful '
          'content we will remove it in accordance with the law.',
    ),
    (
      heading: 'Ownership',
      body:
          'The Flaunze name, logo, app layout and software are owned by us. '
          'The app is for your personal use. You cannot copy, modify or '
          'decompile it. You cannot resell any part.',
    ),
    (
      heading: 'Account Suspension / Closure',
      body:
          '• If you violate our terms, misuse coins/coupons, or if required '
          'by law, we can suspend or close an account, remove content or '
          'restrict certain features.\n'
          '• You can close your account any time: Account Settings > Delete '
          'Account.\n'
          '• Closing your account means losing any coins and unused coupons. '
          'We manage your data as outlined in the Privacy Policy.',
    ),
    (
      heading: 'Guarantees',
      body:
          '• The app is supplied as-is. We cannot guarantee that it will '
          'always be available or error-free.\n'
          '• We cannot guarantee the quality of the designers, pricing, '
          'availability or opening times. We also cannot guarantee that any '
          'bookings will be honoured.\n'
          '• We cannot be held responsible for any losses incurred or '
          'disputes between customers and stores, or for any indirect or '
          'consequential losses, as far as the law allows.\n'
          '• Nothing in these terms affects any of your legal rights that '
          'cannot be waived, such as those under the Consumer Protection '
          'Act, 2019.',
    ),
    (
      heading: 'Bookings',
      body:
          '• A booking is a request. It only counts once the store has '
          'accepted it.\n'
          '• Please be punctual. If you cannot make it, please cancel in the '
          'app at least 1 hour beforehand.\n'
          '• Stores can cancel or alter bookings at their discretion. We will '
          'do our best to help you contact them.\n'
          '• Designers can turn off bookings any time they want.',
    ),
    (
      heading: 'Pricing & Images',
      body:
          'The pricing and images are owned by the store. You will agree the '
          'final price with them and pay directly. An image in the app is not '
          'a guarantee you will receive the exact item shown.',
    ),
    (
      heading: 'Reviews',
      body:
          '• Be honest and only review after visiting/booking.\n'
          '• Reviews are public and your name will show.\n'
          '• Avoid personal information, abuse and false claims. We may '
          'remove any reviews that violate these rules.\n'
          '• Do not receive or ask for a reward for leaving a review.',
    ),
    (
      heading: 'Coins & Coupons',
      body:
          'How to earn coins\n'
          '• You earn 1 coin for liking a post/reel, only once per '
          'post/reel. Unliking and then liking again does not earn coins.\n'
          '• Coins are for the designer whose post/reel you liked. You can '
          'only use them to unlock coupons from that designer.\n\n'
          'No cash value\n'
          '• Coins and coupons have no cash value. You cannot sell, give '
          'away, exchange or pay with them.\n\n'
          'How to unlock and use coupons\n'
          '• Coupons are unlocked with coins. Each coupon has a unique '
          'redemption ID and QR code.\n'
          '• A coupon can only be used once, before it expires, at that '
          'store and on bills of the required minimum amount.\n'
          '• Show the QR code to the store. The designer will scan it or '
          'enter the redemption ID, then enter the true bill amount.\n'
          '• Once unlocked, a coupon keeps the terms it had at that time, '
          'even if the designer changes, pauses or deletes it.\n'
          '• If you show a valid coupon the store must honour it.',
    ),
    (
      heading: 'Fraud',
      body:
          '• If coins/coupons are obtained fraudulently (fake accounts, auto '
          'likes etc.) we can cancel them and suspend any accounts '
          'involved.\n'
          '• We reserve the right to change or stop the coins and coupons '
          'scheme. We will notify you.',
    ),
    (
      heading: 'Your Fault',
      body:
          'If you violate our terms, or your content or interactions with '
          'other users/stores cause a claim, loss or reasonable legal costs '
          'for us, you agree to cover this.',
    ),
    (
      heading: 'Law',
      body:
          'These terms are governed by Indian law. If you have any issues '
          'please contact us first to try to resolve them. If we cannot '
          'resolve the issue it will go to the courts in Delhi.',
    ),
    (
      heading: 'Changes',
      body:
          'We may update these terms. Major changes will be notified in the '
          'app. If you continue to use Flaunze after a change, you agree to '
          'the new terms.',
    ),
    (
      heading: 'Fine Print',
      body:
          'These terms and our Privacy Policy are the entire agreement '
          'between you and us. If any part becomes invalid the rest remains '
          'in force. Failure to enforce something does not mean we have '
          'given up our right.',
    ),
    (heading: 'Contact', body: _contactBlock),
  ];

  // ---------------------------------------------------------------------
  // Customers: Privacy Policy
  // ---------------------------------------------------------------------
  static const customerPrivacy = <({String heading, String body})>[
    (
      heading: 'For Customers',
      body:
          'This tells you what information we collect from you, why, and '
          'what you can do. Designers have their own privacy policy.',
    ),
    (
      heading: '1. About Us',
      body:
          'Flaunze is an app that helps you find fashion designers and '
          'stores local to you. You can view their content, save your '
          'favourites and book a visit. We are located at F 462 Lado Sarai, '
          'New Delhi 110030. Throughout this policy, "we" and "Flaunze" '
          'refer to us.\n\n'
          'Under India\'s data protection law (DPDP Act, 2023), we are the '
          '"data fiduciary". This simply means we decide how and why your '
          'data is used, so we are responsible for looking after it.\n\n'
          'If you have any questions at any point please email us at '
          'help@flaunze.com or visit https://flaunze.com/support.',
    ),
    (
      heading: '2. Information Collected',
      body:
          'Information you give us\n'
          '• Personal details: your name, email and password. We also ask '
          'for your phone number, profile picture and city.\n'
          '• Reviews and ratings.\n'
          '• Booking details: date, time, service and status.\n\n'
          'Information collected while you use the app\n'
          '• Location: real-time GPS or your selected city.\n'
          '• Interactions: posts and reels you liked, designers saved to '
          'your wishlist, and what you viewed/searched.\n'
          '• Coins: your coupons, the redemption ID, QR token and date '
          'used.\n'
          '• Phone details: phone model, operating system, app version and '
          'crash reports. Used to help us fix bugs.\n'
          '• Login token: lets you stay logged in. Saved encrypted on your '
          'phone.\n\n'
          'Information added by others\n'
          '• When you use a store coupon, the designer enters how much was '
          'spent on your bill. This is saved with your coupon.\n\n'
          'Information NOT collected\n'
          'No card or banking details, delivery addresses, chat messages or '
          'contact list. There is no payment, delivery or chat on Flaunze; '
          'you pay the store directly. (On iPhone the calendar permission '
          'may mention contacts, but we will not read them.)',
    ),
    (
      heading: 'Permissions Required on Phone',
      body:
          'The app only asks for these permissions when you use the '
          'feature:\n'
          '• Location (while using the app): asked when you first open the '
          'app or tap the live location button, to show you local '
          'designers. If you decline you can select a city instead.\n'
          '• Camera: used when taking a photo to add. If declined you will '
          'not be able to take photos within the app.\n'
          '• Photos: only used when adding a profile picture. We only upload '
          'the photo you choose.\n'
          '• Calendar: only used when you tap "Add to calendar" while '
          'booking. You can book without it.',
    ),
    (
      heading: '3. Why We Use Your Data',
      body:
          '• To manage your account and keep it secure.\n'
          '• To show you local designers and their distance from you.\n'
          '• To let you book, save to your wishlist, and use coins and '
          'coupons.\n'
          '• To send you notifications about bookings, coins and offers. '
          'These can be turned off.\n'
          '• To prevent fake accounts, reviews and auto likes.\n'
          '• To understand how users interact with the app so we can improve '
          'it.\n'
          '• To respond to complaints and comply with the law.\n\n'
          'We use your data because you consented (e.g. location) or because '
          'we need it to provide the service you requested (e.g. booking).',
    ),
    (
      heading: '4. Location',
      body:
          '• We only use your real-time location while you use the app.\n'
          '• If you do not want to share your location, use the city option. '
          'It does not need GPS.\n'
          '• We use your location to show you local designers and the '
          'distance. We also save it for our records and analytics.\n'
          '• Designers will never see your location.\n'
          '• When you tap the directions button, Google Maps or Apple Maps '
          'opens and receives the store address.\n'
          '• Your phone converts your GPS location to a city name (Google on '
          'Android, Apple on iPhone).\n'
          '• To turn this off go to Profile > My Location or your phone '
          'settings.\n'
          '• We keep your location history for 12 months and then delete or '
          'anonymise it.',
    ),
    (
      heading: '5. Public Information',
      body:
          'Your reviews are public and show your name. All other information '
          'in this policy is private. Please do not put personal information '
          'in your reviews.',
    ),
    (
      heading: '6. Information Seen by Designers',
      body:
          '• Your name when you book, and your phone number if you provided '
          'it.\n'
          '• When you use their coupon: your name, the coupon and the bill '
          'amount they entered.\n'
          '• Totals, for example how many likes a post received. They will '
          'not know who liked it.\n\n'
          'Designers may only use this information to help you through '
          'Flaunze. They cannot share it or market to you outside the app '
          'without your permission.',
    ),
    (
      heading: '7. Sharing Your Data',
      body:
          'We will not sell your data. There are currently no advertising '
          'networks in the app. If this changes we will update this policy '
          'first.\n\n'
          'We may share some information with:\n'
          '• Companies who help us run the app: hosting, image/video '
          'storage, email, push notifications and crash reports. They can '
          'only use your data to do their job.\n'
          '• Google Maps or Apple Maps when you request directions.\n'
          '• The app you choose to share a designer/post with. It receives '
          'the link.\n'
          '• Courts, police or government if required by law.\n'
          '• A new owner if we are ever sold or merged. They must follow '
          'this policy.',
    ),
    (
      heading: '8. Keeping Your Data Safe',
      body:
          'Your data is encrypted in transfer and login tokens are encrypted '
          'on your phone. Only staff who need access can see your data. No '
          'system is 100% secure. If a data breach affects you we will '
          'inform you and the authorities as required by law.',
    ),
    (
      heading: '9. How Long We Keep Your Data',
      body:
          '• Account information: until you delete your account, then '
          'removed within 30 days.\n'
          '• Location information: 12 months.\n'
          '• Booking information: 3 years, in case of disputes.\n'
          '• Coupon usage and bill amounts: 3 years, in case of '
          'disputes/reports.\n'
          '• Reviews and deleted content: removed within 30 days.\n'
          '• Crash logs: 90 days.\n'
          '• Support messages: 2 years.\n'
          'If required by law we will keep your data for longer.',
    ),
    (
      heading: '10. Your Rights',
      body:
          'You have the right to view, amend, download and delete your data. '
          'You can withdraw your consent at any time and turn off '
          'notifications.\n\n'
          'To delete your account go to Account Settings > Delete Account in '
          'the app. You will lose your coins and unused coupons.\n\n'
          'For any other questions email help@flaunze.com. We will respond '
          'within 15 days. If you are not happy with our response you can '
          'complain to the Data Protection Board of India. You can also '
          'appoint someone to exercise these rights on your behalf if you '
          'pass away or are unable to.',
    ),
    (
      heading: '11. Children',
      body:
          'Flaunze is for users over 18 years old. We do not knowingly '
          'collect data from anyone under this age. If you believe a child '
          'has given us their data please let us know and we will delete '
          'it.',
    ),
    (
      heading: '12. Cookies',
      body:
          'There are no cookies in the app. If we add a website or web '
          'analytics in the future we will note it here.',
    ),
    (
      heading: '13. Changes to This Policy',
      body:
          'If we make any major changes we will show a notice in the app. If '
          'required by law we will ask for your consent. The last updated '
          'date at the top always shows the latest version.',
    ),
    (
      heading: '14. Contact and Complaints',
      body:
          '$_contactBlock\n\n'
          'We will acknowledge your complaint within 24 hours and aim to '
          'resolve it within 15 days.',
    ),
  ];

  // ---------------------------------------------------------------------
  // Designers: Terms & Conditions
  // ---------------------------------------------------------------------
  static const designerTerms = <({String heading, String body})>[
    (
      heading: 'For Designers',
      body:
          'These are the ground rules for designers and store owners who '
          'list on Flaunze. Customers have their own separate terms.',
    ),
    (
      heading: '1. Using Flaunze',
      body:
          'Flaunze is a mobile app (Android and iOS) run by Flaunze at F 462 '
          'Lado Sarai, New Delhi 110030, India. When you create an account or '
          'use the app, you agree to these terms and to our Privacy Policy. '
          'If you don\'t agree, please don\'t use the app.\n'
          '• You must be 18 or over.\n'
          '• One account per store or per designer.\n'
          '• Keep your password safe. You\'re responsible for anything that '
          'happens through your account. If you think someone else is using '
          'it, write to help@flaunze.com.\n'
          '• Give us accurate details when you register and keep them up to '
          'date.',
    ),
    (
      heading: '2. What Flaunze Is, and What It Isn\'t',
      body:
          'Flaunze helps customers find designers and stores near them, look '
          'at their work, and visit or book them. That\'s all it does.\n'
          '• We\'re not the sellers. We have no role in any sale or service '
          'between a customer and a store.\n'
          '• There are no payments, no delivery and no chat between users in '
          'the app. Customers pay the store directly, in person.\n'
          '• Any deal a customer makes (buying something or booking a '
          'service) is between the customer and the store.\n'
          '• Designers supply their own listings, photos, prices, hours and '
          'availability. We can\'t guarantee that any of it is accurate or '
          'that the quality will be up to the mark.',
    ),
    (
      heading: '3. Please Don\'t',
      body:
          '• Create fake accounts or pretend to be someone else.\n'
          '• Post fake, paid or misleading reviews, or use bots/tools to '
          'like, follow and review.\n'
          '• Send spam, scrape or copy the app\'s data, or interfere with how '
          'the app works.\n'
          '• Harass, threaten or abuse other people.\n'
          '• Post anything illegal, adult, hateful, defamatory or '
          'misleading, or anything that breaks someone else\'s rights.\n'
          '• Copy another designer\'s work and pass it off as your own.\n'
          '• Misuse coins, coupons, bookings or referrals.',
    ),
    (
      heading: '4. What You Post',
      body:
          '• All the photos, videos, reviews and other content you post are '
          'yours.\n'
          '• You allow Flaunze to publish, resize and promote that content in '
          'the app and in our marketing. This is free, non-exclusive and '
          'worldwide. It ends when you delete the content or your account, '
          'apart from copies already shared or used in published '
          'promotions.\n'
          '• You confirm you own what you post, or have the right to post it, '
          'and that it doesn\'t break the law or anyone\'s rights.\n'
          '• We can remove content which breaches these terms or the law.',
    ),
    (
      heading: '5. Reporting a Problem',
      body:
          'If you see something illegal, a fake review, or someone breaking '
          'these rules, write to help@flaunze.com. You can also reach our '
          'Grievance Officer directly:\n'
          'Name: Sudhanshu Goenka\n'
          'Email: help@flaunze.com\n'
          'Phone: +91-9818645382\n'
          'We\'ll acknowledge your complaint within 24 hours and aim to '
          'resolve it within 15 days. When we\'re told about unlawful content '
          'we remove it as required by law.',
    ),
    (
      heading: '6. Who Owns What',
      body:
          'The Flaunze name, logo, app design and software are all ours. You '
          'can use the app for your own purposes, but you can\'t copy it, '
          'modify it, take it apart to see how it works, or resell any part '
          'of it.',
    ),
    (
      heading: '7. If an Account Is Suspended or Closed',
      body:
          '• We can suspend or close an account, take down content, or limit '
          'features if you break these terms, misuse coins or coupons, or the '
          'law requires us to.\n'
          '• You can close your own account at any time (Account Settings > '
          'Delete Account).\n'
          '• When your store account is closed, any unused coupons expire '
          'and the store\'s page, posts and reels are removed from the app. '
          'We handle your data in accordance with the Privacy Policy.',
    ),
    (
      heading: '8. What We Can\'t Promise',
      body:
          '• The app is provided as is. We can\'t guarantee it will work at '
          'all times or be free of errors.\n'
          '• We can\'t guarantee designer quality, prices, availability or '
          'opening times, or that a booking will in fact be made.\n'
          '• To the extent the law permits, we are not liable for any loss '
          'or dispute between a customer and a store, nor for any indirect '
          'or consequential losses.\n'
          '• None of this takes away rights you have under the law that '
          'can\'t be taken away, including under the Consumer Protection '
          'Act, 2019.',
    ),
    (
      heading: '9. Who Can Join',
      body:
          '• You must be a genuine business or an individual designer.\n'
          '• Your store name, address, hours, services and prices must be '
          'correct and kept up to date.\n'
          '• If the law requires you to provide GST or trade licence details '
          'for your business, you must do so.\n'
          '• We can check your details and ask for proof.',
    ),
    (
      heading: '10. What You Are Responsible For',
      body:
          'Your products, services, pricing, quality, taxes, licences and any '
          'dispute you may have with a customer are all yours. Flaunze is not '
          'responsible for them.',
    ),
    (
      heading: '11. What You Post',
      body:
          '• Only post work that you own or have the right to use.\n'
          '• Don\'t post misleading photos (e.g. results edited to look '
          'better than they are) or other people\'s designs.',
    ),
    (
      heading: '12. Bookings',
      body:
          '• Reply to booking requests in good time.\n'
          '• If you confirm an appointment you must keep it. Keep your '
          'availability up to date.\n'
          '• If you won\'t be taking bookings for a while, switch them off.',
    ),
    (
      heading: '13. Customer Details',
      body:
          'You\'ll see customers\' names and booking details, and for coupons '
          'their names and bill amounts. You must:\n'
          '• use this only to serve that customer through Flaunze;\n'
          '• not market to them outside Flaunze unless they agree;\n'
          '• not share it, sell it or keep it for any other reason.',
    ),
    (
      heading: '14. Fees',
      body:
          'Flaunze is free for designers at the moment. We might introduce a '
          'fee in the future. If we do, we\'ll tell you 30 days before any fee '
          'starts, and you can close your account if you don\'t agree.',
    ),
    (
      heading: '15. Coins and Coupons',
      body:
          'How coins work for your customers\n'
          '• A customer gets 1 coin for each post or reel they like (one coin '
          'per post/reel). Unliking and liking the same post/reel again gets '
          'them nothing.\n'
          '• Coins belong to the designer whose post or reel they were earned '
          'on. A customer can only use them to unlock your coupons.\n'
          '• Coins and coupons aren\'t money. They can\'t be sold, given to '
          'someone else, swapped or used as money.\n\n'
          'Your coupons\n'
          '• You decide the terms of your coupons: the discount, minimum '
          'bill, coin cost, how long it\'s valid and what it covers.\n'
          '• Each coupon a customer unlocks has its own redemption ID and QR '
          'code. It can only be used once (before it expires), only in your '
          'store and only on a bill that meets your minimum amount.\n'
          '• To redeem it, scan the customer\'s QR code or enter the '
          'redemption ID, and enter the correct bill amount.\n'
          '• Once a customer has unlocked a coupon, it keeps the terms it had '
          'at that moment, even if you later edit, pause or delete it.\n'
          '• You must honour a valid coupon if a customer shows one to '
          'you.\n\n'
          'Fraud and changes\n'
          '• We can cancel coins or coupons obtained through fraud, like fake '
          'accounts or automatic likes, and suspend the accounts in '
          'question.\n'
          '• We can change or end the coins and coupons scheme. We\'ll give '
          'due notice when we do.',
    ),
    (
      heading: '16. If Something Goes Wrong Because of You',
      body:
          'If you break these terms, or your content or your dealings with '
          'other users or stores lead to a claim, loss or reasonable legal '
          'cost for Flaunze, you agree to pay it.',
    ),
    (
      heading: '17. Law and Disputes',
      body:
          'These terms are governed by the laws of India. If you have an '
          'issue, please write to us first so we can try to fix it. If it '
          'can\'t be sorted out, it goes to the Delhi courts.',
    ),
    (
      heading: '18. Changes to These Terms',
      body:
          'We may amend these terms at any time. For any significant changes '
          'we\'ll let you know in the app. If you keep using Flaunze after a '
          'change has started, you accept the new terms.',
    ),
    (
      heading: '19. The Small Print',
      body:
          'These terms and the Privacy Policy are the entire agreement '
          'between you and Flaunze. If a part turns out to be invalid, the '
          'rest still stands. If we don\'t enforce something straight away, '
          'that doesn\'t mean we\'ve given up the right.',
    ),
    (heading: '20. Contact Us', body: _contactBlock),
  ];

  // ---------------------------------------------------------------------
  // Designers: Privacy Policy
  // ---------------------------------------------------------------------
  static const designerPrivacy = <({String heading, String body})>[
    (
      heading: 'For Designers',
      body:
          'This Privacy Policy explains how we use your information as a '
          'designer or store owner on the Flaunze app. Customers have a '
          'separate policy.',
    ),
    (
      heading: '1. About Us',
      body:
          'Flaunze is a mobile app that helps users discover local fashion '
          'designers and stores. This policy applies to designers and store '
          'owners who list on the platform. We are based at F 462 Lado '
          'Sarai, New Delhi 110030. In this policy we refer to ourselves as '
          '"we" or "Flaunze".\n\n'
          'As a data fiduciary under India\'s data protection law (DPDP Act, '
          '2023), we are responsible for deciding why and how your data is '
          'used.\n\n'
          'If you have any questions, email us at help@flaunze.com.',
    ),
    (
      heading: '2. Information We Use',
      body:
          'Information you provide\n'
          '• Name, email address, password, phone number and profile '
          'picture.\n'
          '• Store information: store name, address, map pin, opening times, '
          'services and prices.\n'
          '• Images, videos, reels and portfolio.\n'
          '• Business information, including GST number or trade licence (if '
          'required).\n\n'
          'Information collected as you use the app\n'
          '• Coupons you\'ve created, and bill amounts entered when a '
          'customer redeems a coupon.\n'
          '• Bookings: date, time, service and status. Availability.\n'
          '• Phone information: phone model, operating system, app version '
          'and crash reports. This helps us resolve bugs.\n'
          '• Login token: keeps you logged in. It is encrypted and saved on '
          'your phone.\n\n'
          'Information we do NOT use\n'
          'We do not use any card or banking information, delivery '
          'addresses, chats or contact list. There is no payment, delivery or '
          'chat on Flaunze; you receive payments from customers directly. '
          '(The calendar permission on iPhone may mention contacts. We do '
          'not use them.)\n\n'
          'Permissions needed from your phone\n'
          'We only ask for a permission when you use the feature. You can '
          'decline.\n'
          '• Camera: when scanning a customer\'s QR code or adding a photo. '
          'You can enter the redemption ID instead.\n'
          '• Photos: only when adding a profile photo, post, reel or '
          'portfolio. We only upload the images and videos you choose.\n'
          '• Calendar: only when you tap Add to calendar. You can still book '
          'without it.',
    ),
    (
      heading: '3. Why We Use Your Information',
      body:
          '• To manage your account and confirm your store is genuine.\n'
          '• To display your store, posts and reels to local customers.\n'
          '• To manage bookings and coupons.\n'
          '• To notify you of bookings and reviews. These can be turned '
          'off.\n'
          '• To detect fake accounts, fake reviews and coupon abuse.\n'
          '• To understand how the app is used so we can improve it.\n'
          '• To respond to complaints and comply with the law.\n\n'
          'We only use your information where you have consented or where it '
          'is necessary to provide you with a service.',
    ),
    (
      heading: '4. Public Information',
      body:
          'Your store is visible to everyone on Flaunze: your store, posts, '
          'reels, portfolio, collections, services, prices, address and '
          'opening times. Reviews customers leave include the customer\'s '
          'name. Your email address, password, phone number and business '
          'documents are not visible.',
    ),
    (
      heading: '5. Customer Information',
      body:
          'You can see customer names and booking information, and for '
          'coupons, customer names and amounts. You can also see totals, like '
          'how many likes a post received, but not who liked it.\n\n'
          'Only use this information to serve that customer through the app. '
          'Don\'t market to customers outside the app without their consent. '
          'You must not share, sell or keep this information.\n\n'
          'You will never be able to see customer locations.',
    ),
    (
      heading: '6. Sharing Information',
      body:
          'We will never sell your information. There are currently no '
          'advertising networks in the app. If this ever changes we will '
          'update this policy first.\n\n'
          'We do share some information with:\n'
          '• Customers: they see the public information on your store.\n'
          '• Companies who help us run the app: hosting, image and video '
          'storage, email, push notifications and crash reporting. They can '
          'only use your information to do their job for us.\n'
          '• Google Maps or Apple Maps: when a customer requests directions '
          'we share your store location with them.\n'
          '• Courts, police or government: if required by law.\n'
          '• A new owner: if we are ever sold or merged. They must follow '
          'this policy.',
    ),
    (
      heading: '7. Security',
      body:
          'All data is encrypted in transfer, login tokens are encrypted on '
          'your phone, and only staff who need access have access to your '
          'information. No system is completely secure, so if there is a '
          'data breach we will inform you and the authorities as required by '
          'law.',
    ),
    (
      heading: '8. Retention',
      body:
          '• Account & store information: until you delete your account, '
          'then removed within 30 days.\n'
          '• Bookings: 3 years, in case of disputes.\n'
          '• Coupon redemptions & bill amounts: 3 years, in case of disputes '
          '& reports.\n'
          '• Posts, reels & deleted content: 30 days.\n'
          '• Crash logs: 90 days.\n'
          '• Support messages: 2 years.\n'
          'If required by law we will keep data for longer.',
    ),
    (
      heading: '9. Your Rights',
      body:
          'You have the right to view, correct, download or delete your '
          'information. You can withdraw consent at any time and turn off '
          'notifications.\n\n'
          'To delete your account go to Account Settings > Delete Account, or '
          'email help@flaunze.com. This removes your store from Flaunze. Any '
          'unused coupons from your store will end.\n\n'
          'For everything else email help@flaunze.com. We will reply within '
          '15 days. If you\'re not happy with our response you can complain '
          'to the Data Protection Board of India. You can also appoint '
          'someone to use these rights on your behalf if you pass away or are '
          'unable to.',
    ),
    (
      heading: '10. Age',
      body:
          'Flaunze is for people aged 18+. We do not knowingly collect '
          'information from anyone under this age. If you believe a child has '
          'given us their information please let us know and we will delete '
          'it.',
    ),
    (
      heading: '11. Cookies',
      body:
          'We do not use cookies in the app. If we add a website or web '
          'analytics we will state it here.',
    ),
    (
      heading: '12. Changes to This Policy',
      body:
          'We will highlight any major changes in the app. If needed by law '
          'we will ask for your consent. The last updated date at the top '
          'always shows the most up-to-date version.',
    ),
    (
      heading: '13. Contact & Complaints',
      body:
          '$_contactBlock\n\n'
          'We will acknowledge your complaint within 24 hours and aim to '
          'resolve it within 15 days.',
    ),
  ];
}
