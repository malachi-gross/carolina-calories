import 'package:flutter/material.dart';

void showErrorMessage(String errorCode, BuildContext context) {
  String errorMessage;
  debugPrint('Error code: $errorCode');
  switch (errorCode) {
    // Add cases as necessary
    case 'account-exists-with-different-credential':
      errorMessage = 'Account exists with different credential';
      break;
    case 'too-many-requests':
      errorMessage = 'Too many requests';
      break;
    case 'invalid-email':
      errorMessage = 'Invalid email';
      break;
    case 'email-already-in-use':
      errorMessage = 'Email already in use';
      break;
    case 'weak-password':
      errorMessage = 'Weak password';
      break;
    case 'password-mismatch':
      errorMessage = 'Password mismatch';
      break;
    case 'user-not-found':
    case 'wrong-password':
      errorMessage = 'Incorrect email or password';
      break;
    case 'password-unchanged':
      errorMessage = 'Password unchanged';
      break;
    case 'email-unchanged':
      errorMessage = 'Email unchanged';
      break;
    case 'update-failed':
      errorMessage = 'Update failed';
      break;
    case 'fields-empty':
      errorMessage = 'Fields empty';
      break;
    case 'invalid-code':
      errorMessage = 'Invalid code';
      break;
    case 'invalid-address':
      errorMessage = 'Invalid address';
      break;
    case 'requires-recent-login':
      errorMessage = 'Requires recent login\nLog out and log back in';
      break;
    case 'missing-phone-number':
      errorMessage = 'Enter a phone number';
      break;
    case 'invalid-phone-number':
      errorMessage = 'Invalid phone number';
      break;
    default:
      errorMessage = 'An error occurred';
  }

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.white,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              errorMessage,
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
      backgroundColor: Colors.red,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
    ),
  );
}
