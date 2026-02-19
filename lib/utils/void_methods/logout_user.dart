import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../screens/authentication/login.dart';
import '../../screens/authentication/register.dart';
import 'error_message.dart';

Future<void> logoutUser(BuildContext context) async {
  try {
    bool confirmed = await showSignOutConfirmationDialog(context);

    if (confirmed) {
      final prefs = await SharedPreferences.getInstance();
      prefs.setBool('isLoggedIn', false);

      FirebaseAuth.instance.signOut();

      if (!context.mounted) return;
      _navigateToLogin(context);
    }
  } on FirebaseException catch (e) {
    if (!context.mounted) return;
    showErrorMessage(e.code, context);
  }
}

void _navigateToLogin(BuildContext context) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(
      builder: (_) => Login(
        onTap: () => _navigateToRegister(context),
      ),
    ),
    (route) => false,
  );
}

void _navigateToRegister(BuildContext context) {
  Navigator.pushReplacement(
    context,
    MaterialPageRoute(
      builder: (_) => Register(
        onTap: () => _navigateToLogin(context),
      ),
    ),
  );
}

Future<bool> showSignOutConfirmationDialog(BuildContext context) async {
  return await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) {
          return AlertDialog(
            title: const Text('Sign Out'),
            content: const Text('Confirm Sign Out?'),
            actions: [
              TextButton(
                child: const Text('Cancel'),
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
              ),
              TextButton(
                child: const Text('Confirm'),
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
              ),
            ],
          );
        },
      ) ??
      false;
}
