import 'package:flutter/material.dart';

void showSuccessMessage(String successCode, BuildContext context) {
  String successMessage;
  switch (successCode) {
    case 'link-sent':
      successMessage = 'Password reset link sent! Check your inbox';
      break;
    case 'update-successful':
      successMessage = 'Changes saved successfully!';
      break;
    case 'time-added':
      successMessage = 'Mealtime added to your schedule';
      break;
    case 'favorite-added':
      successMessage = 'Added to your favorites!';
      break;
    case 'favorite-removed':
      successMessage = 'Removed from favorites';
      break;
    case 'weight-logged':
      successMessage = 'Weight logged successfully!';
      break;
    case 'weight-entry-deleted':
      successMessage = 'Weight entry deleted';
      break;
    case 'added-entry':
      successMessage = 'Item added to your food log!';
      break;
    case 'profile-saved':
      successMessage = 'Profile updated successfully!';
      break;
    default:
      successMessage = 'Done!';
  }

  const Color successGreen = Color(0xFF0D5E2C);
  const Color accentGreen = Color(0xFF4CAF50);

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: accentGreen,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accentGreen.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline,
              color: accentGreen,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              successMessage,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      backgroundColor: successGreen,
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
