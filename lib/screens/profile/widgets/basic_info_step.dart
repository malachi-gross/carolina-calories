import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../widgets/common/app_text_field.dart';
import '../../../widgets/common/app_dropdown.dart';

/// Step 1: Basic info (name, age, gender).
class BasicInfoStep extends StatelessWidget {
  final int currentStep;
  final TextEditingController nameController;
  final TextEditingController ageController;
  final String gender;
  final ValueChanged<String?> onGenderChanged;

  const BasicInfoStep({
    super.key,
    required this.currentStep,
    required this.nameController,
    required this.ageController,
    required this.gender,
    required this.onGenderChanged,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: currentStep == 0 ? 1.0 : 0.0,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Basic Information',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF13294B),
                ),
              ),
              const SizedBox(height: 24),
              AppTextField(
                controller: nameController,
                label: 'Full Name',
                icon: Icons.person_outline,
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Please enter your name' : null,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: ageController,
                label: 'Age',
                icon: Icons.cake_outlined,
                keyboardType: TextInputType.number,
                suffix: 'years',
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (value) {
                  if (value?.isEmpty ?? true) return 'Required';
                  final age = int.tryParse(value!);
                  if (age == null || age < 13 || age > 120) {
                    return 'Invalid age';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AppDropdown(
                value: gender,
                label: 'Gender',
                icon: Icons.people_outline,
                items: const ['Male', 'Female', 'Other'],
                onChanged: onGenderChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
