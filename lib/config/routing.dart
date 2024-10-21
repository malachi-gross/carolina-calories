import 'package:carolina_calories/homepage.dart';
import 'package:carolina_calories/menu.dart';
import 'package:carolina_calories/profile_setup.dart';
import 'package:go_router/go_router.dart';

import '../authentication/authentication_routing.dart';
import '../authentication/forgot_password.dart';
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
    ],
  );
}
