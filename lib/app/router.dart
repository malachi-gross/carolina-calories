import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../design/tokens.dart';
import '../features/dining/chain_screen.dart';
import '../features/dining/dining_screen.dart';
import '../features/dining/hall_screen.dart';
import '../features/gallery/gallery_screen.dart';
import '../features/me/goals_editor.dart';
import '../features/me/me_screen.dart';
import '../features/onboarding/onboarding_flow.dart';
import '../features/onboarding/splash_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/today/today_screen.dart';
import 'shell.dart';

/// A page that fades in rather than slides. Welcome uses it: its navy
/// covers the screen top from the first frame, so the status bar turns
/// light at once instead of showing dark icons on navy mid-slide.
Page<void> fadePage(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: Motion.medium,
      reverseTransitionDuration: Motion.medium,
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );

abstract final class Routes {
  static const splash = '/splash';
  static const welcome = '/welcome';
  static const onboarding = '/welcome/start';
  static const dining = '/dining';
  static const today = '/today';
  static const progress = '/progress';
  static const me = '/me';
  static const gallery = '/me/gallery';
  static const goals = '/me/goals';
  static String hall(String slug) => '/dining/hall/$slug';
  static String chain(String slug) => '/dining/chain/$slug';
}

/// Where the app should be, given auth and profile state. Pure, so it can be
/// tested without a widget tree.
String? redirectFor({
  required String location,
  required bool authLoading,
  required bool signedIn,
  required bool profileLoading,
  required bool onboarded,
}) {
  if (authLoading || !signedIn || profileLoading) {
    return location == Routes.splash ? null : Routes.splash;
  }
  final inWelcome =
      location == Routes.welcome || location.startsWith('${Routes.welcome}/');
  if (!onboarded) return inWelcome ? null : Routes.welcome;
  if (location == Routes.splash || inWelcome) {
    return Routes.dining;
  }
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref
    ..listen(authStateProvider, (_, _) => refresh.value++)
    ..listen(profileProvider, (_, _) => refresh.value++)
    ..onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final profile = ref.read(profileProvider);
      return redirectFor(
        location: state.matchedLocation,
        authLoading: auth.isLoading,
        signedIn: auth.valueOrNull != null,
        profileLoading: profile.isLoading,
        onboarded: profile.valueOrNull?.onboarded ?? false,
      );
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: Routes.welcome,
        pageBuilder: (_, s) => fadePage(s, const WelcomeScreen()),
        routes: [
          GoRoute(path: 'start', builder: (_, _) => const OnboardingFlow()),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.dining,
                builder: (_, _) => const TabRoot(0, child: DiningScreen()),
                routes: [
                  GoRoute(
                    path: 'hall/:slug',
                    builder: (_, s) =>
                        HallScreen(slug: s.pathParameters['slug']!),
                  ),
                  GoRoute(
                    path: 'chain/:slug',
                    builder: (_, s) =>
                        ChainScreen(slug: s.pathParameters['slug']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.today,
                builder: (_, _) => const TabRoot(1, child: TodayScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.progress,
                builder: (_, _) => const TabRoot(2, child: ProgressScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.me,
                builder: (_, _) => const TabRoot(3, child: MeScreen()),
                routes: [
                  GoRoute(
                    path: 'gallery',
                    builder: (_, _) => const GalleryScreen(),
                  ),
                  GoRoute(
                    path: 'goals',
                    builder: (_, _) => const GoalsEditor(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
