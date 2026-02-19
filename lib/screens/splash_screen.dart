import 'package:carolina_calories/utils/functions/is_account_verified.dart';
import 'package:flutter/material.dart';
import 'package:carolina_calories/utils/functions/is_account_setup.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'authentication/login.dart';
import 'authentication/register.dart';
import 'authentication/email_verification.dart';
import 'profile/profile_setup.dart';
import 'main_shell.dart';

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

    if (isLoggedIn) {
      if (!context.mounted) return;
      if (accountSetup && accountVerified) {
        _navigateToMainShell(context);
      } else if (accountSetup) {
        _navigateToEmailVerification(context);
      } else if (accountVerified) {
        _navigateToProfileSetup(context);
      } else {
        _navigateToEmailVerification(context);
      }
    } else {
      if (!context.mounted) return;
      _navigateToRegister(context);
    }
  }

  void _navigateToMainShell(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const MainShell()),
      (route) => false,
    );
  }

  void _navigateToEmailVerification(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const EmailVerification()),
      (route) => false,
    );
  }

  void _navigateToProfileSetup(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const ProfileSetup()),
      (route) => false,
    );
  }

  void _navigateToRegister(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => Register(
          onTap: () => _navigateToLogin(context),
        ),
      ),
      (route) => false,
    );
  }

  void _navigateToLogin(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => Login(
          onTap: () => _navigateToRegister(context),
        ),
      ),
    );
  }
}
