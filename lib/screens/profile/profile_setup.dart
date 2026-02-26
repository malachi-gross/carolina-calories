import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:carolina_calories/utils/functions/height_utils.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../config/app_theme.dart';
import '../main_shell.dart';
import 'widgets/setup_progress_indicator.dart';
import 'widgets/basic_info_step.dart';
import 'widgets/body_metrics_step.dart';
import 'widgets/goals_step.dart';
import 'widgets/navigation_buttons.dart';

class ProfileSetup extends StatefulWidget {
  final String? initialName;

  const ProfileSetup({super.key, this.initialName});

  @override
  State<ProfileSetup> createState() => _ProfileSetupState();
}

class _ProfileSetupState extends State<ProfileSetup> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _targetWeightController = TextEditingController();
  final TextEditingController _targetWeeksController = TextEditingController();

  String _gender = 'Male';
  String _activityLevel = 'Sedentary';
  String _goal = 'Maintain Weight';
  bool _showWeightTargetFields = false;

  final List<String> _activityLevels = [
    'Sedentary',
    'Lightly Active',
    'Moderately Active',
    'Very Active',
    'Extremely Active'
  ];

  final List<String> _goals = [
    'Lose Weight',
    'Maintain Weight',
    'Gain Weight',
  ];

  bool _isLoading = false;
  int _currentStep = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialName != null && widget.initialName!.isNotEmpty) {
      _nameController.text = widget.initialName!;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _targetWeightController.dispose();
    _targetWeeksController.dispose();
    super.dispose();
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return BasicInfoStep(
          currentStep: _currentStep,
          nameController: _nameController,
          ageController: _ageController,
          gender: _gender,
          onGenderChanged: (value) => setState(() => _gender = value!),
        );
      case 1:
        return BodyMetricsStep(
          currentStep: _currentStep,
          weightController: _weightController,
          heightController: _heightController,
        );
      case 2:
        return GoalsStep(
          currentStep: _currentStep,
          activityLevel: _activityLevel,
          goal: _goal,
          showWeightTargetFields: _showWeightTargetFields,
          weightController: _weightController,
          targetWeightController: _targetWeightController,
          targetWeeksController: _targetWeeksController,
          activityLevels: _activityLevels,
          goals: _goals,
          onActivityLevelChanged: (value) =>
              setState(() => _activityLevel = value!),
          onGoalChanged: (value) {
            setState(() {
              _goal = value!;
              _showWeightTargetFields = value != 'Maintain Weight';
              if (!_showWeightTargetFields) {
                _targetWeightController.clear();
                _targetWeeksController.clear();
              }
            });
          },
        );
      default:
        return const SizedBox.shrink();
    }
  }

  void _handleNextStep() {
    if (_currentStep < 2) {
      if (_formKey.currentState?.validate() ?? false) {
        setState(() => _currentStep++);
      }
    } else {
      _submitForm();
    }
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState?.validate() ?? false) {
      _formKey.currentState?.save();

      setState(() => _isLoading = true);

      try {
        int age = int.parse(_ageController.text);
        double weight = double.parse(_weightController.text);
        double height = parseHeightString(_heightController.text)!;

        // Calculate BMR and target calories
        double bmr;
        if (_gender == 'Male') {
          bmr = 66.47 + (6.24 * weight) + (12.7 * height) - (6.75 * age);
        } else {
          bmr = 655.1 + (4.35 * weight) + (4.7 * height) - (4.7 * age);
        }

        double activityMultiplier = _getActivityMultiplier();
        double maintenanceCalories = bmr * activityMultiplier;
        double targetCalories = _calculateTargetCalories(
            maintenanceCalories, weight);

        Map<String, dynamic> nutritionTargets = _calculateNutritionTargets(
          targetCalories: targetCalories,
          weight: weight,
          age: age,
        );

        Map<String, dynamic> weightGoalData = {};
        if (_showWeightTargetFields) {
          weightGoalData = {
            'startWeight': weight,
            'targetWeight': double.parse(_targetWeightController.text),
            'targetWeeks': int.parse(_targetWeeksController.text),
            'startDate': FieldValue.serverTimestamp(),
            'weeklyWeightLogs': [],
          };
        }

        await _firestore.collection('users').doc(_auth.currentUser!.uid).set({
          'name': _nameController.text,
          'age': age,
          'weight': weight,
          'height': height,
          'gender': _gender,
          'activityLevel': _activityLevel,
          'goal': _goal,
          'nutritionTargets': nutritionTargets,
          'weightGoal': weightGoalData,
          'setupComplete': true,
          'createdAt': FieldValue.serverTimestamp(),
          'accountSetup': true,
        });

        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MainShell()),
          (route) => false,
        );
      } catch (e) {
        showErrorMessage(
            'Error setting up profile. Please try again.', context);
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  double _getActivityMultiplier() {
    switch (_activityLevel) {
      case 'Sedentary':
        return 1.2;
      case 'Lightly Active':
        return 1.375;
      case 'Moderately Active':
        return 1.55;
      case 'Very Active':
        return 1.725;
      case 'Extremely Active':
        return 1.9;
      default:
        return 1.2;
    }
  }

  double _calculateTargetCalories(double maintenanceCalories, double weight) {
    if (_showWeightTargetFields) {
      double targetWeight = double.parse(_targetWeightController.text);
      int targetWeeks = int.parse(_targetWeeksController.text);

      double totalWeightChange = targetWeight - weight;
      double weeklyWeightChange = totalWeightChange / targetWeeks;
      double dailyCalorieAdjustment = (weeklyWeightChange * 3500) / 7;

      double targetCalories = maintenanceCalories + dailyCalorieAdjustment;
      double minSafeCalories = _gender == 'Male' ? 1500 : 1200;
      return targetCalories.clamp(minSafeCalories, double.infinity);
    } else {
      switch (_goal) {
        case 'Lose Weight':
          return maintenanceCalories - 500;
        case 'Gain Weight':
          return maintenanceCalories + 500;
        default:
          return maintenanceCalories;
      }
    }
  }

  Map<String, dynamic> _calculateNutritionTargets({
    required double targetCalories,
    required double weight,
    required int age,
  }) {
    double proteinGoal = weight * 0.8;
    double fatGoal = (targetCalories * 0.25) / 9;
    double carbGoal = (targetCalories - (proteinGoal * 4) - (fatGoal * 9)) / 4;

    double fiberGoal;
    if (_gender == 'Male' && age <= 50) {
      fiberGoal = 38.0;
    } else if (_gender == 'Male') {
      fiberGoal = 30.0;
    } else if (_gender == 'Female' && age <= 50) {
      fiberGoal = 25.0;
    } else {
      fiberGoal = 21.0;
    }

    double saturatedFatGoal = (targetCalories * 0.08) / 9;
    double transFatGoal = (targetCalories * 0.01) / 9;

    return {
      'calories': targetCalories.round(),
      'protein': proteinGoal.round(),
      'carbs': carbGoal.round(),
      'fat': fatGoal.round(),
      'saturatedFat': saturatedFatGoal.round(),
      'transFat': transFatGoal.round(),
      'cholesterol': 300,
      'fiber': fiberGoal.round(),
      'sugar': (carbGoal * 0.1).round(),
      'calcium': age <= 50 ? 1000 : 1200,
      'iron': (_gender == 'Female' && age <= 50) ? 18 : 8,
      'potassium': 3500,
      'vitaminD': age <= 70 ? 15 : 20,
      'sodium': 2300,
    };
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 200,
              floating: false,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppTheme.carolinaBlue,
                        AppTheme.carolinaBlue.withValues(alpha: 0.8),
                      ],
                    ),
                  ),
                  child: const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.fitness_center,
                          size: 60,
                          color: Colors.white,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Let\'s Get Started!',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                title: Text(
                  'Step ${_currentStep + 1} of 3',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      SetupProgressIndicator(currentStep: _currentStep),
                      const SizedBox(height: 24),
                      _buildCurrentStep(),
                      const SizedBox(height: 32),
                      NavigationButtons(
                        currentStep: _currentStep,
                        isLoading: _isLoading,
                        onBack: () => setState(() => _currentStep--),
                        onNext: _handleNextStep,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
