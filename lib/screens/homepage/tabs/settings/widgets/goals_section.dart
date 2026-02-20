import 'package:flutter/material.dart';

import '../../../../../config/app_theme.dart';
import '../../../../../widgets/common/app_text_field.dart';
import '../../../../../widgets/common/app_dropdown.dart';

/// Section for editing goals and activity level.
class GoalsSection extends StatelessWidget {
  final String activityLevel;
  final String goal;
  final bool manualGoals;
  final bool showWeightTargetFields;
  final TextEditingController weightController;
  final TextEditingController targetWeightController;
  final TextEditingController targetWeeksController;
  final List<String> activityLevels;
  final List<String> goals;
  final ValueChanged<String?> onActivityLevelChanged;
  final ValueChanged<String?> onGoalChanged;
  final ValueChanged<bool> onManualGoalsChanged;

  const GoalsSection({
    super.key,
    required this.activityLevel,
    required this.goal,
    required this.manualGoals,
    required this.showWeightTargetFields,
    required this.weightController,
    required this.targetWeightController,
    required this.targetWeeksController,
    required this.activityLevels,
    required this.goals,
    required this.onActivityLevelChanged,
    required this.onGoalChanged,
    required this.onManualGoalsChanged,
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
              Icon(Icons.flag_outlined, color: Color(0xFF4B9CD3)),
              SizedBox(width: 12),
              Text(
                'Goals & Activity',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF13294B),
                ),
              ),
            ],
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
                if (value?.isEmpty ?? true) return null;
                final targetWeight = double.tryParse(value!);
                final currentWeight = double.tryParse(weightController.text);
                if (targetWeight == null ||
                    targetWeight < 50 ||
                    targetWeight > 500) {
                  return 'Invalid weight';
                }
                if (goal == 'Lose Weight' && targetWeight >= currentWeight!) {
                  return 'Target weight must be less than current weight';
                }
                if (goal == 'Gain Weight' && targetWeight <= currentWeight!) {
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
                if (value?.isEmpty ?? true) return null;
                final weeks = int.tryParse(value!);
                if (weeks == null || weeks < 1 || weeks > 52) {
                  return 'Please enter 1-52 weeks';
                }
                return null;
              },
            ),
          ],
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text(
              'Set Custom Nutrition Targets',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Color(0xFF13294B),
              ),
            ),
            subtitle: const Text(
              'Manually manage your daily nutrition goals',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
            value: manualGoals,
            onChanged: onManualGoalsChanged,
            activeTrackColor: AppTheme.carolinaBlue,
          ),
        ],
      ),
    );
  }
}
