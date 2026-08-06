import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:oneid/app/router/route_names.dart';
import 'package:oneid/features/auth/presentation/pages/otp_verification_page.dart';
import 'package:oneid/features/auth/presentation/pages/phone_login_page.dart';
import 'package:oneid/features/documents/presentation/pages/documents_page.dart';
import 'package:oneid/features/family/presentation/pages/family_page.dart';
import 'package:oneid/features/home/presentation/pages/home_page.dart';
import 'package:oneid/features/home/presentation/pages/navigation_shell.dart';
import 'package:oneid/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:oneid/features/profile/presentation/pages/profile_setup_page.dart';
import 'package:oneid/features/scanner/presentation/pages/scanner_page.dart';
import 'package:oneid/features/settings/presentation/pages/settings_page.dart';
import 'package:oneid/features/splash/presentation/pages/splash_screen.dart';
import 'package:oneid/features/auth/presentation/pages/pin_lock_page.dart';
import 'package:oneid/features/auth/presentation/pages/pin_setup_page.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: RouteNames.splash,
  routes: [
    GoRoute(
      path: RouteNames.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: RouteNames.onboarding,
      builder: (context, state) => const OnboardingPage(),
    ),
    GoRoute(
      path: RouteNames.login,
      builder: (context, state) => const PhoneLoginPage(),
    ),
    GoRoute(
      path: RouteNames.otp,
      builder: (context, state) {
        final phoneNumber = state.extra as String? ?? '';
        return OtpVerificationPage(phoneNumber: phoneNumber);
      },
    ),
    GoRoute(
      path: RouteNames.profileSetup,
      builder: (context, state) => const ProfileSetupPage(),
    ),
    GoRoute(
      path: RouteNames.pinSetup,
      builder: (context, state) => const PinSetupPage(),
    ),
    GoRoute(
      path: RouteNames.pinLock,
      builder: (context, state) => const PinLockPage(),
    ),
    
    // Stateful Shell Route for Bottom Navigation Bar
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return NavigationShell(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.home,
              builder: (context, state) => const HomePage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.documents,
              builder: (context, state) => const DocumentsPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.scanner,
              builder: (context, state) => const ScannerPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.family,
              builder: (context, state) => const FamilyPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.settings,
              builder: (context, state) => const SettingsPage(),
            ),
          ],
        ),
      ],
    ),
  ],
);
