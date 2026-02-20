/// Converts total inches to feet and inches.
/// Returns a record of (feet, inches).
(int, int) inchesToFeetAndInches(double totalInches) {
  final feet = totalInches ~/ 12;
  final inches = (totalInches % 12).round();
  return (feet, inches);
}

/// Converts feet and inches to total inches.
double feetAndInchesToInches(int feet, int inches) {
  return (feet * 12 + inches).toDouble();
}

/// Formats a height in inches for display as "X' Y"".
/// Example: 73.0 -> "6' 1""
String formatHeightForDisplay(double totalInches) {
  final (feet, inches) = inchesToFeetAndInches(totalInches);
  return "$feet' $inches\"";
}

/// Parses a height string like "6' 1"" or "6' 1" to total inches.
/// Returns null if the string cannot be parsed.
double? parseHeightString(String? input) {
  if (input == null || input.isEmpty) return null;

  // Remove quotes and extra whitespace, normalize
  var cleaned = input.trim();
  cleaned = cleaned.replaceAll('"', '').replaceAll("'", ' ');

  // Split by whitespace
  final parts = cleaned.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();

  if (parts.isEmpty || parts.length > 2) return null;

  final feet = int.tryParse(parts[0]);
  if (feet == null) return null;

  final inches = parts.length > 1 ? int.tryParse(parts[1]) : 0;
  if (inches == null) return null;

  return feetAndInchesToInches(feet, inches);
}

/// Validates a height string and returns an error message or null if valid.
/// Valid range: 36 inches (3 feet) to 96 inches (8 feet).
/// Inches portion must be 0-11.
String? validateHeight(String? value) {
  if (value == null || value.isEmpty) return 'Required';

  final totalInches = parseHeightString(value);
  if (totalInches == null) return 'Invalid format';

  // Check inches portion is 0-11
  final (_, inches) = inchesToFeetAndInches(totalInches);
  if (inches < 0 || inches > 11) return 'Inches must be 0-11';

  // Check valid height range
  if (totalInches < 36) return 'Height too short';
  if (totalInches > 96) return 'Height too tall';

  return null;
}
