import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/screens/authentication/email_verification.dart';
import 'package:carolina_calories/screens/homepage/homepage.dart';
import 'package:carolina_calories/screens/homepage/pages/account_page.dart';
import 'package:carolina_calories/screens/homepage/pages/favorites_page.dart';
import 'package:carolina_calories/screens/homepage/pages/food_log/food_log_page.dart';
import 'package:carolina_calories/screens/homepage/pages/meal_pages/external/external_menu.dart';
import 'package:carolina_calories/screens/homepage/pages/meal_pages/external/external_nutrition_info.dart';
import 'package:carolina_calories/screens/homepage/pages/meal_pages/internal/carolina_menu.dart';
import 'package:carolina_calories/screens/homepage/pages/meal_pages/internal/carolina_nutrition_info.dart';
import 'package:carolina_calories/screens/homepage/pages/meal_pages/manual_entry.dart';
import 'package:carolina_calories/screens/homepage/pages/meal_pages/select_area.dart';
import 'package:carolina_calories/screens/homepage/pages/meal_pages/select_location.dart';
import 'package:carolina_calories/screens/profile/profile_setup.dart';
import 'package:carolina_calories/screens/authentication/forgot_password.dart';
import 'package:carolina_calories/screens/authentication/login.dart';
import 'package:carolina_calories/screens/authentication/register.dart';
import 'package:carolina_calories/screens/splash_screen.dart';
import 'package:carolina_calories/services/firebase_menu_service.dart';
import 'package:go_router/go_router.dart';

import '../screens/authentication/reset_confirmation.dart';
import '../screens/homepage/pages/meal_planner/meal_planner.dart';

GoRouter createRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      // Initial Route
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashScreen(),
      ),

      // Authentication Routes
      GoRoute(
        path: '/login',
        builder: (context, state) => Login(
          onTap: () => context.go('/register'),
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => Register(
          onTap: () => context.go('/login'),
        ),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPassword(),
      ),
      GoRoute(
        path: '/reset-confirmation',
        builder: (context, state) {
          final String email = state.extra as String;
          return ResetConfirmation(email: email);
        },
      ),
      GoRoute(
        path: '/email-verification',
        builder: (context, state) => const EmailVerification(),
      ),

      // Main App Routes
      GoRoute(
        path: '/homepage',
        builder: (context, state) => Homepage(
          navigationArgs: state.extra as Map<String, dynamic>?,
        ),
      ),
      GoRoute(
        path: '/account-page',
        builder: (context, state) => const AccountPage(),
      ),

      // Food and Meal Related Routes
      GoRoute(
          path: '/food-log',
          builder: (context, state) {
            final Map<String, dynamic> params =
                state.extra as Map<String, dynamic>;
            return FoodLog(
              nutritionTargets: params['nutritionTargets'],
              isWeightGain: params['isWeightGain'] as bool,
            );
          }),
      GoRoute(
        path: '/favorites-page',
        builder: (context, state) => FavoritesPage(
          nutritionTargets: state.extra as Map<String, dynamic>?,
        ),
      ),
      GoRoute(
        path: '/select-area',
        builder: (context, state) => SelectArea(
          nutritionTargets: state.extra as Map<String, dynamic>?,
        ),
      ),
      GoRoute(
        path: '/select-location',
        builder: (context, state) {
          final Map<String, dynamic> params =
              state.extra as Map<String, dynamic>;
          return SelectLocation(
            nutritionTargets:
                params['nutritionTargets'] as Map<String, dynamic>?,
            selectedArea: params['selectedArea'] as String,
            locations: params['locations'] as List<LocationData>,
          );
        },
      ),
      GoRoute(
        path: '/manual-entry',
        builder: (context, state) => ManualEntry(
          nutritionTargets: state.extra as Map<String, dynamic>?,
        ),
      ),

      // Menu Routes
      GoRoute(
        path: '/carolina-menu',
        builder: (context, state) {
          final Map<String, dynamic> params =
              state.extra as Map<String, dynamic>;
          return CarolinaMenu(
            urlIdentifier: params['urlIdentifier'] as String,
            locationName: params['locationName'] as String,
            nutritionTargets:
                params['nutritionTargets'] as Map<String, dynamic>?,
          );
        },
      ),
      GoRoute(
        path: '/external-menu',
        builder: (context, state) {
          final Map<String, dynamic> params =
              state.extra as Map<String, dynamic>;
          return ExternalMenu(
            menuModel: params['menuModel']
                as Map<String, Map<String, List<FoodEntry>>>,
            label: params['label'] as String,
            nutritionTargets:
                params['nutritionTargets'] as Map<String, dynamic>?,
          );
        },
      ),

      // Nutrition Info Routes
      GoRoute(
        path: '/carolina-nutrition-info',
        builder: (context, state) {
          final Map<String, dynamic> params =
              state.extra as Map<String, dynamic>;
          return CarolinaNutritionInfo(
            foodItem: params['foodItem'] as FoodItem,
            nutritionTargets:
                params['nutritionTargets'] as Map<String, dynamic>?,
          );
        },
      ),
      GoRoute(
        path: '/external-nutrition-info',
        builder: (context, state) {
          final Map<String, dynamic> params =
              state.extra as Map<String, dynamic>;
          return ExternalNutritionInfo(
            foodEntry: params['foodEntry'] as FoodEntry,
            nutritionTargets:
                params['nutritionTargets'] as Map<String, dynamic>?,
          );
        },
      ),

      // Profile Routes
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileSetup(),
      ),
      GoRoute(
        path: '/profileSetup',
        builder: (context, state) => const ProfileSetup(),
      ),

      GoRoute(
        path: '/meal-planner',
        builder: (context, state) => MealPlanner(
          nutritionTargets: state.extra as Map<String, dynamic>?,
        ),
      ),
    ],
  );
}
