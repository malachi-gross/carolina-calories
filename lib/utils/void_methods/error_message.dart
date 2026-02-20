import 'package:flutter/material.dart';
import 'package:carolina_calories/config/app_theme.dart';

void showErrorMessage(String errorCode, BuildContext context) {
  String errorMessage;
  debugPrint('Error code: $errorCode');
  switch (errorCode) {
    case 'account-exists-with-different-credential':
      errorMessage = 'This email is linked to a different sign-in method';
      break;
    case 'too-many-requests':
      errorMessage = 'Too many attempts. Please wait a few minutes';
      break;
    case 'invalid-email':
      errorMessage = 'Please enter a valid email address';
      break;
    case 'email-already-in-use':
      errorMessage = 'This email is already registered. Try signing in';
      break;
    case 'weak-password':
      errorMessage = 'Password must be at least 6 characters';
      break;
    case 'password-mismatch':
      errorMessage = "Passwords don't match. Please try again";
      break;
    case 'user-not-found':
    case 'wrong-password':
      errorMessage = 'Incorrect email or password. Please try again';
      break;
    case 'password-unchanged':
      errorMessage = 'New password must be different from current';
      break;
    case 'email-unchanged':
      errorMessage = 'New email must be different from current';
      break;
    case 'update-failed':
      errorMessage = 'Unable to save changes. Please try again';
      break;
    case 'fields-empty':
      errorMessage = 'Please fill in all required fields';
      break;
    case 'invalid-code':
      errorMessage = 'Invalid or expired code. Request a new one';
      break;
    case 'invalid-address':
      errorMessage = 'Please enter a valid address';
      break;
    case 'requires-recent-login':
      errorMessage = 'For security, please sign out and back in';
      break;
    case 'missing-phone-number':
      errorMessage = 'Please enter a phone number';
      break;
    case 'invalid-phone-number':
      errorMessage = 'Please enter a valid phone number';
      break;
    case 'weight-entry-failed':
      errorMessage = "Couldn't save weight entry. Please try again";
      break;
    case 'delete-failed':
      errorMessage = "Couldn't delete entry. Please try again";
      break;
    case 'favorite-failed':
      errorMessage = "Couldn't update favorites. Please try again";
      break;
    case 'entry-add-failed':
      errorMessage = "Couldn't add item to your log. Please try again";
      break;
    case 'profile-update-failed':
      errorMessage = "Couldn't save profile. Please try again";
      break;
    default:
      errorMessage = 'Something went wrong. Please try again';
  }

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFEF5350),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFEF5350).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.error_outline,
              color: Color(0xFFEF5350),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              errorMessage,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      backgroundColor: AppTheme.navyBlue,
      behavior: SnackBarBehavior.floating,
      elevation: 6,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  );
}
