import 'package:flutter/material.dart';

/// Amber-colored info box reminding users to check spam/junk folders.
class SpamFolderNote extends StatelessWidget {
  const SpamFolderNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.amber.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.info_outline,
            color: Colors.amber,
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              "Don't see the email? Check your spam or junk folder.",
              style: TextStyle(
                fontSize: 13,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
