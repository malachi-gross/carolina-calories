import 'package:flutter/material.dart';

import '../../../widgets/common/app_text_field.dart';
import '../../../widgets/common/app_dropdown.dart';

/// Step 3: Goals and activity level.
class GoalsStep extends StatelessWidget {
  final int currentStep;
  final String activityLevel;
  final String goal;
  final bool showWeightTargetFields;
  final TextEditingController weightController;
  final TextEditingController targetWeightController;
  final TextEditingController targetWeeksController;
  final List<String> activityLevels;
  final List<String> goals;
  final ValueChanged<String?> onActivityLevelChanged;
  final ValueChanged<String?> onGoalChanged;

  const GoalsStep({
    super.key,
    required this.currentStep,
    required this.activityLevel,
    required this.goal,
    required this.showWeightTargetFields,
    required this.weightController,
    required this.targetWeightController,
    required this.targetWeeksController,
    required this.activityLevels,
    required this.goals,
    required this.onActivityLevelChanged,
    required this.onGoalChanged,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: currentStep == 2 ? 1.0 : 0.0,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Goals & Activity',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF13294B),
                ),
              ),
              const SizedBox(height: 24),
              AppDropdown(
                value: activityLevel,
                label: 'Activity Level',
                icon: Icons.directions_run_outlined,
                items: activityLevels,
                onChanged: onActivityLevelChanged,
              ),
              const SizedBox(height: 16),
              AppDropdown(
                value: goal,
                label: 'Goal',
                icon: Icons.track_changes_outlined,
                items: goals,
                onChanged: onGoalChanged,
              ),
              if (showWeightTargetFields) ...[
                const SizedBox(height: 16),
                AppTextField(
                  controller: targetWeightController,
                  label: 'Target Weight (Optional)',
                  icon: Icons.monitor_weight_outlined,
                  suffix: 'lbs',
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value?.isEmpty ?? true) return 'Required';
                    final targetWeight = double.tryParse(value!);
                    final currentWeight =
                        double.tryParse(weightController.text);
                    if (targetWeight == null ||
                        targetWeight < 50 ||
                        targetWeight > 500) {
                      return 'Invalid weight';
                    }
                    if (goal == 'Lose Weight' &&
                        targetWeight >= currentWeight!) {
                      return 'Target weight must be less than current weight';
                    }
                    if (goal == 'Gain Weight' &&
                        targetWeight <= currentWeight!) {
                      return 'Target weight must be greater than current weight';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: targetWeeksController,
                  label: 'Target Timeframe (Optional)',
                  icon: Icons.calendar_today_outlined,
                  suffix: 'weeks',
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value?.isEmpty ?? true) return 'Required';
                    final weeks = int.tryParse(value!);
                    if (weeks == null || weeks < 1 || weeks > 52) {
                      return 'Please enter 1-52 weeks';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 24),
              const Text(
                "We'll calculate your nutrition targets",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF13294B),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Don't worry, you can always change them later",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
