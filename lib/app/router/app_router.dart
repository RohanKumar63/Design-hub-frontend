import 'package:go_router/go_router.dart';

import '../../features/user/auth/presentation/screens/account_created_screen.dart';
import '../../features/user/auth/presentation/screens/login_screen.dart';
import '../../features/user/auth/presentation/screens/profile_setup_screen.dart';
import '../../features/auth/presentation/screens/role_selection_screen.dart';
import '../../features/user/auth/presentation/screens/signup_screen.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/user/bookings/presentation/screens/bookings_screen.dart';
import '../../features/user/profile/presentation/screens/profile_screen.dart';
import '../../features/user/discovery/presentation/screens/user_home_screen.dart';
import '../../features/user/discovery/presentation/screens/user_search_screen.dart';
import '../../features/user/discovery/presentation/screens/search_results_screen.dart';
import '../../features/user/designer_profile/presentation/screens/designer_profile_screen.dart';
import '../../core/widgets/coming_soon_screen.dart';
import '../../features/user/shell/presentation/screens/user_shell.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../features/auth/presentation/screens/verify_otp_screen.dart';
import '../../features/designer/auth/presentation/screens/designer_login_screen.dart';
import 'app_routes.dart';

// TODO(confirm): role guards and deep links come with the home screens.
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.welcome,
  routes: [
    GoRoute(path: AppRoutes.welcome, builder: (_, _) => const WelcomeScreen()),
    GoRoute(
      path: AppRoutes.role,
      builder: (_, _) => const RoleSelectionScreen(),
    ),
    GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
    GoRoute(path: AppRoutes.signup, builder: (_, _) => const SignupScreen()),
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
    // TODO(confirm): replaced by the designer shell (own bottom nav) once designed.
    GoRoute(
      path: AppRoutes.designerHome,
      builder: (_, _) => const ComingSoonScreen(title: 'Designer Dashboard'),
    ),
    // ---- User section ----
    // Every user-section page lives in this shell so the bottom nav is shared.
    // Branch order must match the UserTab enum.
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => UserShell(navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (_, _) => const UserHomeScreen(),
              routes: [
                // Pushed from the home search bar; keeps the bottom nav.
                GoRoute(
                  path: 'search',
                  builder: (_, _) => const UserSearchScreen(),
                  routes: [
                    GoRoute(
                      path: 'results',
                      builder: (_, state) => SearchResultsScreen(
                        query: state.extra is String
                            ? state.extra! as String
                            : '',
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: 'designer/:id',
                  builder: (_, state) => DesignerProfileScreen(
                    designerId: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.feed,
              builder: (_, _) => const ComingSoonScreen(title: 'Feed'),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.reels,
              builder: (_, _) => const ComingSoonScreen(title: 'Reels'),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.bookings,
              builder: (_, _) => const BookingsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.profile,
              builder: (_, _) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
