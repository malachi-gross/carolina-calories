import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../screens/authentication/login.dart';
import '../../screens/authentication/register.dart';
import 'error_message.dart';

Future<void> deleteUser(BuildContext context) async {
  try {
    bool confirmed = await showDeleteConfirmationDialog(context);
    if (!confirmed) return;

    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid;
    if (user == null || uid == null) return;

    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (!context.mounted) return;
      showErrorMessage(e.code, context);
      return;
    }

    await FirebaseFirestore.instance.collection('users').doc(uid).delete();

    final prefs = await SharedPreferences.getInstance();
    prefs.setBool('isLoggedIn', false);

    if (!context.mounted) return;
    _navigateToRegister(context);
  } catch (e) {
    if (!context.mounted) return;
    showErrorMessage('', context);
  }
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

Future<bool> showDeleteConfirmationDialog(BuildContext context) async {
  return await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) {
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text(
              'Delete Account',
              style: TextStyle(
                color: Color(0xFF13294B),
                fontWeight: FontWeight.bold,
              ),
            ),
            content: const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Are you sure you want to delete your account?',
                  style: TextStyle(fontSize: 16),
                ),
                SizedBox(height: 12),
                Text(
                  'This action cannot be undone and all your data will be permanently deleted.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.red,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: Color(0xFF4B9CD3)),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Delete',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          );
        },
      ) ??
      false;
}
