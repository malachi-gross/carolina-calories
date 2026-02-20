import 'package:flutter/material.dart';

import '../../utils/formatters/height_input_formatter.dart';
import '../../utils/functions/height_utils.dart';

/// A specialized text field for height input in feet/inches format.
/// Auto-formats as user types (e.g., "5 10" becomes "5' 10"").
/// Validates range: 3' to 8' (36-96 inches).
class HeightTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool enabled;

  const HeightTextField({
    super.key,
    required this.controller,
    this.label = 'Height',
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [HeightInputFormatter()],
      validator: validateHeight,
      enabled: enabled,
      decoration: InputDecoration(
        labelText: label,
        hintText: "5' 10\"",
        prefixIcon: const Icon(
          Icons.height_outlined,
          color: Color(0xFF4B9CD3),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4B9CD3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4B9CD3), width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        filled: true,
        fillColor: enabled ? Colors.grey.shade50 : Colors.grey.shade100,
      ),
    );
  }
}
