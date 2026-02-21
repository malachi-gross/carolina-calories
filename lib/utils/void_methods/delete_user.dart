import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../screens/authentication/login.dart';
import '../../screens/authentication/register.dart';
import '../../services/favorites_service.dart';
import '../../services/food_log_service.dart';
import '../../services/meal_plan_service.dart';
import '../../services/user_service.dart';
import 'error_message.dart';

Future<void> deleteUser(BuildContext context) async {
  try {
    bool confirmed = await showDeleteConfirmationDialog(context);
    if (!confirmed) return;

    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid;
    if (user == null || uid == null) return;

    // Show loading dialog for immediate feedback
    if (context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );
    }

    try {
      // 1. Stop all listeners and clear service state first
      // This prevents "permission denied" errors when the user is signed out
      if (context.mounted) {
        context.read<UserService>().clear();
        context.read<FoodLogService>().clear();
        context.read<FavoritesService>().clear();
        context.read<MealPlanService>().clear();
      }

      // 2. Delete user's Firestore document while still authenticated
      // This is important because rules require an authenticated user to be the owner
      try {
        await FirebaseFirestore.instance.collection('users').doc(uid).delete();
      } catch (e) {
        debugPrint('Error deleting user Firestore document: $e');
        // Continue even if Firestore deletion fails, as Auth deletion is the priority
      }

      // 3. Delete the Firebase Auth user
      await user.delete();

      // 4. Clean up local preferences
      final prefs = await SharedPreferences.getInstance();
      prefs.setBool('isLoggedIn', false);

      if (!context.mounted) return;

      // Close loading dialog before navigating
      Navigator.pop(context);
      _navigateToRegister(context);
    } on FirebaseAuthException catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context); // Close loading dialog
      showErrorMessage(e.code, context);
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context); // Close loading dialog
      showErrorMessage('', context);
    }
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
