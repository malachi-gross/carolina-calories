import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../widgets/common/app_text_field.dart';
import '../../../../../widgets/common/app_dropdown.dart';

/// Section for editing personal information (name, age, gender, weight, height).
class PersonalInfoSection extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController ageController;
  final TextEditingController weightController;
  final TextEditingController heightController;
  final String gender;
  final ValueChanged<String?> onGenderChanged;

  const PersonalInfoSection({
    super.key,
    required this.nameController,
    required this.ageController,
    required this.weightController,
    required this.heightController,
    required this.gender,
    required this.onGenderChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.person_outline, color: Color(0xFF4B9CD3)),
              SizedBox(width: 12),
              Text(
                'Personal Information',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF13294B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          AppTextField(
            controller: nameController,
            label: 'Full Name',
            icon: Icons.badge_outlined,
            validator: (value) =>
                value?.isEmpty ?? true ? 'Please enter your name' : null,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: AppTextField(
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
              ),
              const SizedBox(width: 16),
              Expanded(
                child: AppDropdown(
                  value: gender,
                  label: 'Gender',
                  icon: Icons.people_outline,
                  items: const ['Male', 'Female', 'Other'],
                  onChanged: onGenderChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: weightController,
                  label: 'Weight',
                  icon: Icons.monitor_weight_outlined,
                  suffix: 'lbs',
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value?.isEmpty ?? true) return 'Required';
                    final weight = double.tryParse(value!);
                    if (weight == null || weight < 50 || weight > 500) {
                      return 'Invalid weight';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: AppTextField(
                  controller: heightController,
                  label: 'Height',
                  icon: Icons.height_outlined,
                  suffix: 'inches',
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value?.isEmpty ?? true) return 'Required';
                    final height = double.tryParse(value!);
                    if (height == null || height < 36 || height > 96) {
                      return 'Invalid height';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
