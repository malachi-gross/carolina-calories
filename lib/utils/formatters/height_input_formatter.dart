import 'package:flutter/services.dart';

/// Custom TextInputFormatter for height input in feet/inches format.
/// Auto-formats as user types:
/// - "6" -> "6'"
/// - "61" -> "6' 1"" (auto-transitions to inches after single digit feet)
/// - "6 1" -> "6' 1""
/// Handles backspace gracefully and limits inches to 0-11.
class HeightInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final newText = newValue.text;

    // Allow empty
    if (newText.isEmpty) {
      return newValue;
    }

    // Extract only digits from input
    final digitsOnly = newText.replaceAll(RegExp(r'[^0-9]'), '');

    if (digitsOnly.isEmpty) {
      return const TextEditingValue(text: '');
    }

    // For height, feet is always a single digit (3-8 range)
    // So first digit is feet, remaining digits are inches
    final feet = digitsOnly[0];
    final inchesDigits = digitsOnly.length > 1 ? digitsOnly.substring(1) : '';

    String formatted;
    int cursorPosition;

    if (inchesDigits.isNotEmpty) {
      // User has entered inches
      var inches = inchesDigits;

      // Limit inches to valid values (0-11)
      final inchesNum = int.tryParse(inches);
      if (inchesNum != null && inchesNum > 11) {
        // Cap at 11
        inches = '11';
      }

      formatted = "$feet' $inches\"";
      cursorPosition = formatted.length - 1; // Before the closing quote
    } else {
      // Just feet so far
      formatted = "$feet'";
      cursorPosition = formatted.length;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorPosition),
    );
  }
}
