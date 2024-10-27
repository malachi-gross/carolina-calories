import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'error_message.dart';

Future<void> logoutUser(BuildContext context) async {
  try {
    bool confirmed = await showSignOutConfirmationDialog(context);

    if (confirmed) {
      final prefs = await SharedPreferences.getInstance();
      prefs.setBool('isLoggedIn', false);

      FirebaseAuth.instance.signOut();

      if (!context.mounted) return;
      context.go('/login');
    }
  } on FirebaseException catch (e) {
    if (!context.mounted) return;
    showErrorMessage(e.code, context);
  }
}

Future<bool> showSignOutConfirmationDialog(BuildContext context) async {
  return await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Sign Out'),
            content: const Text('Confirm Sign Out?'),
            actions: [
              TextButton(
                child: const Text('Cancel'),
                onPressed: () {
                  context.pop(false);
                },
              ),
              TextButton(
                child: const Text('Confirm'),
                onPressed: () {
                  context.pop(true);
                },
              ),
            ],
          );
        },
      ) ??
      false;
}
