import 'package:flutter/material.dart';

void showSuccessMessage(String successCode, BuildContext context) {
  String successMessage;
  switch (successCode) {
    // Add cases as necessary
    case 'link-sent':
      successMessage = 'Link sent';
      break;
    case 'update-successful':
      successMessage = 'Update successful';
      break;
    case 'time-added':
      successMessage = 'Time added';
      break;
    case 'favorite-added':
      successMessage = 'Favorite added';
      break;
    case 'favorite-removed':
      successMessage = 'Favorite removed';
      break;
    default:
      successMessage = 'Action successful';
  }

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.check_circle_outline_sharp,
            color: Colors.white,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              successMessage,
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
      backgroundColor: Colors.green,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
    ),
  );
}
