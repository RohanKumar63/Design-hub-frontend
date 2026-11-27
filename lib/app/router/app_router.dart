import '../../features/legal/domain/legal.dart';
import '../../features/legal/presentation/legal_screen.dart';
import '../../features/designer/insights/presentation/insights_screens.dart';
import '../../features/designer/content/presentation/widgets/content_actions.dart'
    show ContentKind;
import '../../features/designer/reviews/presentation/reviews_screen.dart';
import '../../features/designer/coupons/domain/designer_coupon.dart';
import '../../features/designer/coupons/presentation/screens/designer_coupon_screens.dart';
import '../../features/designer/coupons/presentation/screens/redeem_coupon_screens.dart';
import '../../features/designer/bookings/presentation/screens/client_profile_screen.dart';
import '../../features/designer/account/presentation/screens/deactivate_account_screen.dart';
import '../../features/designer/store_location/presentation/screens/store_location_screen.dart';
import '../../features/designer/profile/presentation/screens/expertise_screens.dart';
import '../../features/user/discovery/presentation/screens/designer_map_screen.dart';
import '../../features/user/following/presentation/screens/following_screen.dart';
import '../../features/user/bookings/presentation/screens/user_booking_details_screen.dart';
import '../../features/user/account/presentation/screens/account_security_screens.dart';
import '../../features/reporting/presentation/screens/blocked_stores_screen.dart';
import '../../features/reporting/presentation/screens/my_reports_screen.dart';
import '../theme/app_colors.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/not_found_screen.dart';
import '../../features/user/auth/presentation/screens/account_created_screen.dart';
import '../../features/user/auth/presentation/screens/login_screen.dart';
import '../../features/user/auth/presentation/screens/profile_setup_screen.dart';
import '../../features/auth/presentation/screens/role_selection_screen.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/user/auth/presentation/screens/signup_otp_screen.dart';
import '../../features/user/auth/presentation/screens/signup_screen.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/user/booking_flow/domain/booking_request.dart';
import '../../features/user/booking_flow/presentation/screens/book_appointment_screen.dart';
import '../../features/user/booking_flow/presentation/screens/booking_confirmed_screen.dart';
import '../../features/user/bookings/presentation/screens/booking_list_screen.dart';
import '../../features/user/discovery/presentation/screens/all_styles_screen.dart';
import '../../features/user/notifications/presentation/screens/user_notifications_screen.dart';
import '../../features/user/rewards/presentation/screens/wallet_screens.dart';
import '../../features/user/wishlist/presentation/screens/wishlist_screen.dart';
import '../../features/user/bookings/presentation/screens/bookings_screen.dart';
import '../../features/user/portfolio/presentation/screens/collection_gallery_screen.dart';
import '../../features/user/portfolio/presentation/screens/portfolio_screen.dart';
import '../../features/user/feed/presentation/screens/user_feed_screen.dart';
import '../../features/user/profile/presentation/screens/profile_screen.dart';
import '../../features/user/discovery/domain/discovery_models.dart';
import '../../features/user/discovery/presentation/screens/user_home_screen.dart';
import '../../features/user/discovery/presentation/screens/user_search_screen.dart';
import '../../features/user/discovery/presentation/screens/search_results_screen.dart';
import '../../features/user/designer_profile/presentation/screens/designer_posts_screen.dart';
import '../../features/user/designer_profile/presentation/screens/designer_profile_screen.dart';
import '../../features/user/designer_profile/presentation/screens/services_screen.dart';
import '../../features/user/shell/presentation/screens/user_shell.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../features/auth/presentation/screens/verify_otp_screen.dart';
import '../../features/designer/auth/presentation/screens/designer_login_screen.dart';
import '../../features/designer/auth/presentation/screens/designer_signup_screen.dart';
import '../../features/designer/auth/presentation/screens/verification_screen.dart';
import '../../features/designer/store_setup/domain/store_setup_models.dart';
import '../../features/designer/store_setup/presentation/screens/store_basic_info_screen.dart';
import '../../features/designer/store_setup/presentation/screens/store_services_screen.dart';
import '../../features/designer/store_setup/presentation/screens/store_live_screen.dart';
import '../../features/designer/store_setup/presentation/screens/store_portfolio_screen.dart';
import '../../features/designer/store_setup/presentation/screens/store_preview_screen.dart';
import '../../features/designer/bookings/presentation/screens/booking_details_screen.dart';
import '../../features/designer/bookings/presentation/screens/booking_history_screen.dart';
import '../../features/designer/dashboard/presentation/screens/designer_dashboard_screen.dart';
import '../../features/designer/services/presentation/screens/manage_services_screen.dart';
import '../../features/designer/shell/presentation/screens/designer_shell.dart';
import '../../features/designer/profile/presentation/screens/my_profile_screen.dart';
import '../../features/designer/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/designer/account/presentation/screens/account_deleted_screen.dart';
import '../../features/designer/account/presentation/screens/change_password_screen.dart';
import '../../features/designer/account/presentation/screens/delete_account_screen.dart';
import '../../features/designer/account/presentation/screens/notification_settings_screen.dart';
import '../../features/designer/support/presentation/screens/contact_support_screen.dart';
import '../../features/designer/support/presentation/screens/faq_list_screen.dart';
import '../../features/user/designer_profile/presentation/widgets/profile_header.dart';
import '../../features/reels/domain/reel.dart';
import '../../features/reels/presentation/screens/reels_screen.dart';
import '../../features/designer/content/presentation/screens/my_reels_screen.dart';
import '../../features/designer/content/presentation/screens/my_store_screen.dart';
import '../../features/designer/content/presentation/screens/post_editor_screen.dart';
import '../../features/designer/content/presentation/screens/reel_editor_screen.dart';
import '../../features/designer/notifications/presentation/screens/designer_notifications_screen.dart';
import '../../features/designer/portfolio/presentation/screens/add_portfolio_screen.dart';
import '../../features/designer/portfolio/presentation/screens/my_portfolio_screen.dart';
import '../../features/designer/portfolio/presentation/screens/portfolio_category_screen.dart';
import '../../features/designer/services/presentation/screens/service_form_screen.dart';
import '../../features/designer/availability/presentation/screens/add_unavailable_screen.dart';
import '../../features/designer/availability/presentation/screens/booking_calendar_screen.dart';
import '../../features/designer/availability/presentation/screens/my_availability_screen.dart';
import '../../features/user/account/presentation/screens/location_preferences_screen.dart';
import '../../features/user/account/presentation/screens/user_account_settings_screen.dart';
import '../../features/user/account/presentation/screens/user_edit_profile_screen.dart';
import '../../features/user/account/presentation/screens/user_help_screen.dart';
import '../../features/user/account/presentation/screens/user_notification_settings_screen.dart';
import 'app_routes.dart';
import 'auth_guard.dart';
import '../../core/config/app_features.dart';

/// The top-level navigator. Pages placed on it cover the bottom nav.
final _rootNavigatorKey = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: AppRoutes.welcome,
  // Login required, and each role stays on its own side (auth_guard.dart).
  // Booking pages also need booking switched on (auth_guard.dart); the
  // router re-checks when the switch changes.
  redirect: (_, state) => appRedirect(state.uri.path),
  refreshListenable: AppFeatures.instance,
  // An address that matches no page.
  errorBuilder: (_, _) => const NotFoundScreen(),
  routes: [
    GoRoute(path: AppRoutes.welcome, builder: (_, _) => const WelcomeScreen()),
    GoRoute(
      path: AppRoutes.role,
      builder: (_, _) => const RoleSelectionScreen(),
    ),
    GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
    GoRoute(
      path: AppRoutes.legalPattern,
      builder: (_, state) => LegalScreen(
        doc: LegalDoc.fromSlug(state.pathParameters['doc']!) ?? LegalDoc.terms,
      ),
    ),
    GoRoute(
      path: AppRoutes.userNotifications,
      builder: (_, _) => const UserNotificationsScreen(),
    ),
    GoRoute(path: AppRoutes.signup, builder: (_, _) => const SignupScreen()),
    GoRoute(
      path: AppRoutes.signupVerify,
      // Only reachable from Sign Up: a deep link has no sign-up in progress.
      redirect: (_, state) =>
          state.extra is SignupChallenge ? null : AppRoutes.signup,
      builder: (_, state) =>
          SignupOtpScreen(challenge: state.extra! as SignupChallenge),
    ),
    GoRoute(
      path: AppRoutes.profileSetup,
      builder: (_, state) => ProfileSetupScreen(
        args: state.extra is ProfileSetupArgs
            ? state.extra! as ProfileSetupArgs
            : const ProfileSetupArgs(),
      ),
    ),
    GoRoute(
      path: AppRoutes.success,
      builder: (_, state) => AccountCreatedScreen(
        name: state.extra is String ? state.extra! as String : 'there',
      ),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      builder: (_, _) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: AppRoutes.verifyOtp,
      builder: (_, state) => VerifyOtpScreen(
        email: state.extra is String ? state.extra! as String : 'your email',
      ),
    ),
    GoRoute(
      path: AppRoutes.resetPassword,
      builder: (_, state) => ResetPasswordScreen(
        args: state.extra is ResetPasswordArgs
            ? state.extra! as ResetPasswordArgs
            : const ResetPasswordArgs(email: '', otp: ''),
      ),
    ),
    // ---- Designer section ----
    GoRoute(
      path: AppRoutes.designerLogin,
      builder: (_, _) => const DesignerLoginScreen(),
    ),
    GoRoute(
      path: AppRoutes.designerSignup,
      builder: (_, _) => const DesignerSignupScreen(),
    ),
    GoRoute(
      path: AppRoutes.designerVerification,
      builder: (_, _) => const VerificationScreen(),
    ),
    GoRoute(
      path: AppRoutes.storeBasicInfo,
      builder: (_, _) => const StoreBasicInfoScreen(),
    ),
    GoRoute(
      path: AppRoutes.storeServices,
      builder: (_, state) => StoreServicesScreen(draft: _draftFrom(state)),
    ),
    GoRoute(
      path: AppRoutes.storePortfolio,
      builder: (_, state) => StorePortfolioScreen(draft: _draftFrom(state)),
    ),
    GoRoute(
      path: AppRoutes.storePreview,
      builder: (_, state) => StorePreviewScreen(draft: _draftFrom(state)),
    ),
    GoRoute(
      path: AppRoutes.storeLive,
      builder: (_, _) => const StoreLiveScreen(),
    ),
    // Designer forms: full screen over the shell.
    GoRoute(
      path: AppRoutes.designerServiceNew,
      builder: (_, _) => const ServiceFormScreen(),
    ),
    GoRoute(
      path: '/designer/service/:id',
      builder: (_, state) =>
          ServiceFormScreen(serviceId: state.pathParameters['id']),
    ),
    GoRoute(
      path: AppRoutes.designerPortfolioNew,
      builder: (_, _) => const AddPortfolioScreen(),
    ),
    GoRoute(
      path: '/designer/portfolio-category/:id',
      builder: (_, state) =>
          PortfolioCategoryScreen(categoryId: state.pathParameters['id']!),
    ),
    // Designer's own store + content tools: full screen over the shell.
    GoRoute(
      path: AppRoutes.designerStore,
      builder: (_, state) => MyStoreScreen(
        initialTab: DesignerTab.values.firstWhere(
          (t) => t.name == state.uri.queryParameters['tab'],
          orElse: () => DesignerTab.store,
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.designerReelsManage,
      builder: (_, _) => const MyReelsScreen(),
    ),
    GoRoute(
      path: AppRoutes.designerPostNew,
      builder: (_, _) => const PostEditorScreen(),
    ),
    GoRoute(
      path: '/designer/content/post/:id',
      builder: (_, state) =>
          PostEditorScreen(postId: state.pathParameters['id']),
    ),
    GoRoute(
      path: AppRoutes.designerReelNew,
      builder: (_, _) => const ReelEditorScreen(),
    ),
    GoRoute(
      path: '/designer/content/reel/:id',
      builder: (_, state) =>
          ReelEditorScreen(reelId: state.pathParameters['id']),
    ),
    // Designer's own reels: full screen over the designer shell.
    GoRoute(
      path: '/designer/reels',
      builder: (_, state) => ReelsScreen(
        scope: const MyReels(),
        startReelId: state.uri.queryParameters['start'],
      ),
    ),
    // After deletion there is no account, so this page has no designer nav.
    GoRoute(
      path: AppRoutes.designerAccountDeleted,
      builder: (_, _) => const AccountDeletedScreen(),
    ),
    // Every designer page after setup lives in this shell so the bottom nav
    // is shared. Branch order must match the DesignerTab enum.
    StatefulShellRoute.indexedStack(
      builder: (_, state, shell) =>
          DesignerShell(navigationShell: shell, location: state.uri.toString()),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.designerHome,
              builder: (_, _) => const DesignerDashboardScreen(),
              routes: [
                GoRoute(
                  path: 'notifications',
                  builder: (_, _) => const DesignerNotificationsScreen(),
                ),
                GoRoute(
                  path: 'analytics',
                  builder: (_, _) => const AnalyticsScreen(),
                ),
                GoRoute(
                  path: 'insights/:kind/:id',
                  builder: (_, state) => ContentInsightsScreen(
                    kind: state.pathParameters['kind'] == 'reel'
                        ? ContentKind.reel
                        : ContentKind.post,
                    contentId: state.pathParameters['id']!,
                  ),
                ),
                GoRoute(
                  path: 'reviews',
                  builder: (_, _) => const ReviewsScreen(),
                ),
                GoRoute(
                  path: 'coupons',
                  builder: (_, _) => const DesignerCouponsScreen(),
                  routes: [
                    GoRoute(
                      path: 'new',
                      builder: (_, _) => const CouponFormScreen(),
                    ),
                    // Before ':id' so "redeem" is not read as a coupon id.
                    GoRoute(
                      path: 'redeem',
                      builder: (_, _) => const RedeemCouponScreen(),
                      routes: [
                        GoRoute(
                          path: ':rid',
                          builder: (_, state) => RedemptionScreen(
                            redemptionId: state.pathParameters['rid']!,
                            initial: state.extra is CouponRedemption
                                ? state.extra! as CouponRedemption
                                : null,
                          ),
                        ),
                      ],
                    ),
                    GoRoute(
                      path: ':id',
                      builder: (_, state) => CouponFormScreen(
                        couponId: state.pathParameters['id']!,
                      ),
                    ),
                  ],
                ),

                GoRoute(
                  path: 'booking/:id',
                  builder: (_, state) => BookingDetailsScreen(
                    bookingId: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.designerBookings,
              builder: (_, _) => const BookingHistoryScreen(),
              routes: [
                // Before ':id', so "calendar" is not read as a booking id.
                GoRoute(
                  path: 'calendar',
                  builder: (_, _) => const BookingCalendarScreen(),
                  routes: [
                    GoRoute(
                      path: 'unavailable',
                      builder: (_, state) => AddUnavailableScreen(
                        initialDate: _dateParam(
                          state.uri.queryParameters['date'],
                        ),
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: 'client/:name',
                  builder: (_, state) => ClientProfileScreen(
                    clientName: state.pathParameters['name']!,
                  ),
                ),
                GoRoute(
                  path: ':id',
                  builder: (_, state) => BookingDetailsScreen(
                    bookingId: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.designerServices,
              builder: (_, _) => const ManageServicesScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.designerPortfolio,
              builder: (_, _) => const MyPortfolioScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.designerAccount,
              builder: (_, _) => const MyProfileScreen(),
              routes: [
                GoRoute(
                  path: 'edit',
                  builder: (_, _) => const EditProfileScreen(),
                ),
                GoRoute(
                  path: 'availability',
                  builder: (_, _) => const MyAvailabilityScreen(),
                ),
                // Same calendar as Bookings → View Calendar; its pages stay
                // in the Profile tab.
                GoRoute(
                  path: 'calendar',
                  builder: (_, _) => const BookingCalendarScreen(
                    calendarPath: AppRoutes.designerProfileCalendar,
                    bookingPath: AppRoutes.designerProfileCalendarBooking,
                  ),
                  routes: [
                    GoRoute(
                      path: 'unavailable',
                      builder: (_, state) => AddUnavailableScreen(
                        initialDate: _dateParam(
                          state.uri.queryParameters['date'],
                        ),
                      ),
                    ),
                    GoRoute(
                      path: 'booking/:id',
                      builder: (_, state) => BookingDetailsScreen(
                        bookingId: state.pathParameters['id']!,
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: 'notifications',
                  builder: (_, _) => const NotificationSettingsScreen(),
                ),
                GoRoute(
                  path: 'password',
                  builder: (_, _) => const ChangePasswordScreen(),
                ),
                GoRoute(
                  path: 'activity',
                  builder: (_, _) =>
                      const LoginActivityScreen(inDesignerShell: true),
                ),
                GoRoute(
                  path: 'delete',
                  builder: (_, _) => const DeleteAccountScreen(),
                  routes: [
                    GoRoute(
                      path: 'deactivate',
                      builder: (_, _) => const DeactivateAccountScreen(),
                    ),
                  ],
                ),
                GoRoute(
                  path: 'location',
                  builder: (_, _) => const StoreLocationScreen(),
                ),
                GoRoute(
                  path: 'about',
                  builder: (_, _) => const AboutMeScreen(),
                ),
                GoRoute(
                  path: 'skills',
                  builder: (_, _) => const SkillsScreen(),
                ),
                GoRoute(
                  path: 'support',
                  builder: (_, _) => const ContactSupportScreen(),
                  routes: [
                    GoRoute(
                      path: 'faqs',
                      builder: (_, state) => FaqListScreen(
                        topicId: state.uri.queryParameters['topic'],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    // ---- Booking flow (full screen, no bottom nav) ----
    GoRoute(
      path: AppRoutes.bookAppointmentPattern,
      builder: (_, state) => BookAppointmentScreen(
        designerId: state.pathParameters['id']!,
        initialServiceId: state.uri.queryParameters['service'],
      ),
      routes: [
        GoRoute(
          path: 'confirmed',
          // The confirmation needs the picked slot; without it (e.g. a
          // reload) send the user back to the designer page.
          redirect: (_, state) => state.extra is BookingRequest
              ? null
              : AppRoutes.designerProfile(state.pathParameters['id']!),
          builder: (_, state) =>
              BookingConfirmedScreen(request: state.extra! as BookingRequest),
        ),
      ],
    ),
    // ---- Store posts as a feed (full screen) ----
    GoRoute(
      path: AppRoutes.designerPostsPattern,
      builder: (_, state) => DesignerPostsScreen(
        designerId: state.pathParameters['id']!,
        startPostId: state.uri.queryParameters['start'],
      ),
    ),
    // ---- Store reel player (full screen, that designer's reels only) ----
    GoRoute(
      path: AppRoutes.designerReelsPattern,
      builder: (_, state) => ReelsScreen(
        scope: DesignerReels(state.pathParameters['id']!),
        startReelId: state.uri.queryParameters['start'],
      ),
    ),
    // ---- Portfolio (full screen, no bottom nav) ----
    GoRoute(
      path: AppRoutes.portfolioPattern,
      builder: (_, state) =>
          PortfolioScreen(designerId: state.pathParameters['id']!),
      routes: [
        // Slides up as a sheet over the dimmed portfolio page.
        GoRoute(
          path: ':collectionId',
          pageBuilder: (_, state) => CustomTransitionPage<void>(
            key: state.pageKey,
            opaque: false,
            barrierColor: AppColors.scrim,
            transitionDuration: const Duration(milliseconds: 280),
            reverseTransitionDuration: const Duration(milliseconds: 220),
            child: CollectionGalleryScreen(
              designerId: state.pathParameters['id']!,
              collectionId: state.pathParameters['collectionId']!,
            ),
            transitionsBuilder: (_, animation, _, child) => SlideTransition(
              position:
                  Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
                      .chain(CurveTween(curve: Curves.easeOutCubic))
                      .animate(animation),
              child: child,
            ),
          ),
        ),
      ],
    ),
    // ---- User section ----
    // Every user-section page lives in this shell so the bottom nav is shared.
    // Branch order must match the UserTab enum.
    StatefulShellRoute.indexedStack(
      builder: (_, state, shell) =>
          UserShell(navigationShell: shell, location: state.uri.toString()),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (_, _) => const UserHomeScreen(),
              routes: [
                // The city label on Home / search.
                GoRoute(
                  path: 'location',
                  builder: (_, _) => const LocationPreferencesScreen(),
                ),
                // Explore by Style → See all; keeps the bottom nav.
                GoRoute(
                  path: 'styles',
                  builder: (_, _) => const AllStylesScreen(),
                ),
                // Pushed from the home search bar; keeps the bottom nav.
                GoRoute(
                  path: 'search',
                  builder: (_, _) => const UserSearchScreen(),
                  routes: [
                    GoRoute(
                      path: 'results',
                      builder: (_, state) => switch (state.extra) {
                        final SearchRequest r => SearchResultsScreen(
                          query: r.query,
                          filters: r.filters,
                        ),
                        final String query => SearchResultsScreen(query: query),
                        _ => const SearchResultsScreen(query: ''),
                      },
                      routes: [
                        GoRoute(
                          path: 'map',
                          builder: (_, state) => switch (state.extra) {
                            final MapViewArgs a => DesignerMapScreen(
                              designers: a.designers,
                              query: a.query,
                            ),
                            _ => const DesignerMapScreen(designers: []),
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                // A store page covers the bottom nav (full screen); Back
                // returns to the tab it was opened from.
                GoRoute(
                  path: 'designer/:id',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (_, state) => DesignerProfileScreen(
                    designerId: state.pathParameters['id']!,
                    initialTab: DesignerTab.values.firstWhere(
                      (t) => t.name == state.uri.queryParameters['tab'],
                      orElse: () => DesignerTab.store,
                    ),
                  ),
                  routes: [_servicesRoute],
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.feed,
              builder: (_, _) => const UserFeedScreen(),
              routes: [
                GoRoute(
                  path: 'following',
                  builder: (_, _) => const FollowingScreen(),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.reels,
              builder: (_, state) => ReelsScreen(
                scope: const AllReels(),
                startReelId: state.uri.queryParameters['start'],
              ),
              routes: [
                // "View Store" from a reel; Back returns to the reel. Full
                // screen, like every store page.
                GoRoute(
                  path: 'designer/:id',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (_, state) => DesignerProfileScreen(
                    designerId: state.pathParameters['id']!,
                  ),
                  routes: [_servicesRoute],
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.bookings,
              builder: (_, _) => const BookingsScreen(),
              routes: [
                // Before ':id', so these are not read as booking ids.
                GoRoute(
                  path: 'upcoming',
                  builder: (_, _) =>
                      const BookingListScreen(kind: BookingListKind.upcoming),
                ),
                GoRoute(
                  path: 'past',
                  builder: (_, _) =>
                      const BookingListScreen(kind: BookingListKind.past),
                ),
                GoRoute(
                  path: ':id',
                  builder: (_, state) => UserBookingDetailsScreen(
                    bookingId: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.profile,
              builder: (_, _) => const ProfileScreen(),
              routes: [
                GoRoute(
                  path: 'edit',
                  builder: (_, _) => const UserEditProfileScreen(),
                ),
                GoRoute(
                  path: 'location',
                  builder: (_, _) => const LocationPreferencesScreen(),
                ),
                GoRoute(
                  path: 'help',
                  builder: (_, _) => const UserHelpScreen(),
                ),
                GoRoute(
                  path: 'wishlist',
                  builder: (_, _) => const WishlistScreen(),
                ),
                GoRoute(
                  path: 'coins',
                  builder: (_, _) => const WalletScreen(),
                  routes: [
                    GoRoute(
                      path: 'my-coupons',
                      builder: (_, _) => const MyCouponsScreen(),
                    ),
                    GoRoute(
                      path: 'designer/:id',
                      builder: (_, state) => DesignerWalletScreen(
                        designerId: state.pathParameters['id']!,
                      ),
                    ),
                    GoRoute(
                      path: 'coupon/:id',
                      builder: (_, state) => CouponDetailsScreen(
                        couponId: state.pathParameters['id']!,
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: 'notifications',
                  builder: (_, _) => const UserNotificationSettingsScreen(),
                ),
                GoRoute(
                  path: 'account',
                  builder: (_, _) => const UserAccountSettingsScreen(),
                  routes: [
                    GoRoute(
                      path: 'password',
                      builder: (_, _) => const UserChangePasswordScreen(),
                    ),
                    GoRoute(
                      path: 'activity',
                      builder: (_, _) => const LoginActivityScreen(),
                    ),
                    GoRoute(
                      path: 'privacy',
                      builder: (_, _) => const DataPrivacyScreen(),
                    ),
                    GoRoute(
                      path: 'reports',
                      builder: (_, _) => const MyReportsScreen(),
                    ),
                    GoRoute(
                      path: 'blocked',
                      builder: (_, _) => const BlockedStoresScreen(),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);

/// "Our Services" under a store page (Home and Reels tabs). Full screen like
/// the store; Back returns to the store.
final GoRoute _servicesRoute = GoRoute(
  path: 'services',
  // Sub-routes default to the tab's navigator, which sits under the store.
  parentNavigatorKey: _rootNavigatorKey,
  builder: (_, state) =>
      ServicesScreen(designerId: state.pathParameters['id']!),
);

/// "2026-9-22" → that day; `null` when missing or malformed.
DateTime? _dateParam(String? value) {
  final parts = value?.split('-').map(int.tryParse).toList();
  if (parts == null || parts.length != 3 || parts.contains(null)) return null;
  return DateTime(parts[0]!, parts[1]!, parts[2]!);
}

/// Store-setup steps hand the draft forward through `extra`.
StoreSetupDraft _draftFrom(GoRouterState state) =>
    state.extra is StoreSetupDraft
    ? state.extra! as StoreSetupDraft
    : const StoreSetupDraft();
