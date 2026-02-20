import 'package:flutter/material.dart';

import '../../../widgets/common/app_text_field.dart';

/// Step 2: Body metrics (weight, height).
class BodyMetricsStep extends StatelessWidget {
  final int currentStep;
  final TextEditingController weightController;
  final TextEditingController heightController;

  const BodyMetricsStep({
    super.key,
    required this.currentStep,
    required this.weightController,
    required this.heightController,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: currentStep == 1 ? 1.0 : 0.0,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Body Metrics',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF13294B),
                ),
              ),
              const SizedBox(height: 24),
              AppTextField(
                controller: weightController,
                label: 'Current Weight',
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
              const SizedBox(height: 16),
              AppTextField(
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
            ],
          ),
        ),
      ),
    );
  }
}
