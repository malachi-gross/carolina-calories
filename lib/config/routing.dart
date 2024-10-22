import 'package:carolina_calories/screens/homepage/homepage.dart';
import 'package:carolina_calories/screens/meal_finder/menu.dart';
import 'package:carolina_calories/screens/profile/profile_setup.dart';
import 'package:go_router/go_router.dart';

import '../screens/authentication/authentication_routing.dart';
import '../screens/authentication/forgot_password.dart';
import '../splash_screen.dart';

GoRouter createRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) {
          return const SplashScreen();
        },
      ),
      GoRoute(
        path: '/homepage',
        builder: (context, state) {
          return const Homepage();
        },
      ),
      GoRoute(
        path: '/authRouting',
        builder: (context, state) {
          return const AuthenticationRouting();
        },
      ),
      GoRoute(
        path: '/forgotPassword',
        builder: (context, state) {
          return const ForgotPassword();
        },
      ),
      GoRoute(
        path: '/profileSetup',
        builder: (context, state) {
          return const ProfileSetup();
        },
      ),
      GoRoute(
        path: '/menu',
        builder: (context, state) {
          return const MenuPage();
        },
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) {
          return const ProfileSetup();
        },
      ),
    ],
  );
}
