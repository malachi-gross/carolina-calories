import 'package:carolina_calories/utils/functions/is_account_verified.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:carolina_calories/utils/functions/is_account_setup.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  Widget build(BuildContext context) {
    checkUserLoginStatus(context);
    return const Scaffold(
      body: SafeArea(
        child: Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }

  Future<void> checkUserLoginStatus(BuildContext context) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    bool accountSetup = await isAccountSetup();
    bool accountVerified = await isAccountVerified();

    // prefs.setBool('isLoggedIn', false);
    // context.go('/login');
    // return;

    if (isLoggedIn) {
      if (!context.mounted) return;
      if (accountSetup && accountVerified) {
        context.go('/homepage', extra: {});
      } else if (accountSetup) {
        context.go('/email-verification');
      } else if (accountVerified) {
        context.go('/profile');
      } else {
        context.go('/email-verification');
      }
    } else {
      if (!context.mounted) return;
      context.go('/login');
    }
  }
}
