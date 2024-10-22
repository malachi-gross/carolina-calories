import 'package:carolina_calories/utils/void_methods/error_message.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class ProfileSetup extends StatefulWidget {
  const ProfileSetup({super.key});

  @override
  State<ProfileSetup> createState() => _ProfileSetupState();
}

class _ProfileSetupState extends State<ProfileSetup> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String _name = '';
  int _age = 0;
  double _weight = 0;
  double _height = 0;
  String _gender = 'Male';
  String _activityLevel = 'Sedentary';
  String _goal = 'Maintain Weight';

  bool _isLoading = false;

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

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Profile Setup'),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF4B9CD3), Color(0xFF13294B)],
              ),
            ),
          ),
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildWelcomeSection(),
                  const SizedBox(height: 24),
                  _buildPersonalInfoSection(),
                  const SizedBox(height: 24),
                  _buildGoalsSection(),
                  const SizedBox(height: 32),
                  _buildSubmitButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeSection() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Welcome to Carolina Calories!',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF13294B),
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Let\'s set up your profile to personalize your nutrition goals.',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildPersonalInfoSection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Personal Information',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF13294B),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              decoration: const InputDecoration(
                labelText: 'Name',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter your name';
                }
                return null;
              },
              onSaved: (value) => _name = value ?? '',
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Age',
                      border: OutlineInputBorder(),
                      suffixText: 'years',
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      final age = int.tryParse(value);
                      if (age == null || age < 13 || age > 120) {
                        return 'Invalid age';
                      }
                      return null;
                    },
                    onSaved: (value) => _age = int.tryParse(value ?? '0') ?? 0,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Gender',
                      border: OutlineInputBorder(),
                    ),
                    value: _gender,
                    items: ['Male', 'Female', 'Other']
                        .map((gender) => DropdownMenuItem(
                              value: gender,
                              child: Text(gender),
                            ))
                        .toList(),
                    onChanged: (value) => setState(() => _gender = value!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Weight',
                      border: OutlineInputBorder(),
                      suffixText: 'lbs',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      final weight = double.tryParse(value);
                      if (weight == null || weight < 50 || weight > 500) {
                        return 'Invalid weight';
                      }
                      return null;
                    },
                    onSaved: (value) =>
                        _weight = double.tryParse(value ?? '0') ?? 0,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Height',
                      border: OutlineInputBorder(),
                      suffixText: 'inches',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      final height = double.tryParse(value);
                      if (height == null || height < 36 || height > 96) {
                        return 'Invalid height';
                      }
                      return null;
                    },
                    onSaved: (value) =>
                        _height = double.tryParse(value ?? '0') ?? 0,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalsSection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Goals & Activity',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF13294B),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Activity Level',
                border: OutlineInputBorder(),
              ),
              value: _activityLevel,
              items: _activityLevels
                  .map((level) => DropdownMenuItem(
                        value: level,
                        child: Text(level),
                      ))
                  .toList(),
              onChanged: (value) => setState(() => _activityLevel = value!),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Goal',
                border: OutlineInputBorder(),
              ),
              value: _goal,
              items: _goals
                  .map((goal) => DropdownMenuItem(
                        value: goal,
                        child: Text(goal),
                      ))
                  .toList(),
              onChanged: (value) => setState(() => _goal = value!),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return ElevatedButton(
      onPressed: _isLoading ? null : _submitForm,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF4B9CD3),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: _isLoading
          ? const CircularProgressIndicator(color: Colors.white)
          : const Text(
              'Complete Setup',
              style: TextStyle(fontSize: 18),
            ),
    );
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState?.validate() ?? false) {
      _formKey.currentState?.save();

      setState(() => _isLoading = true);

      try {
        // Calculate BMR using Harris-Benedict equation
        double bmr;
        if (_gender == 'Male') {
          bmr = 66.47 + (6.24 * _weight) + (12.7 * _height) - (6.75 * _age);
        } else {
          bmr = 655.1 + (4.35 * _weight) + (4.7 * _height) - (4.7 * _age);
        }

        // Calculate activity multiplier
        double activityMultiplier;
        switch (_activityLevel) {
          case 'Sedentary':
            activityMultiplier = 1.2;
            break;
          case 'Lightly Active':
            activityMultiplier = 1.375;
            break;
          case 'Moderately Active':
            activityMultiplier = 1.55;
            break;
          case 'Very Active':
            activityMultiplier = 1.725;
            break;
          case 'Extremely Active':
            activityMultiplier = 1.9;
            break;
          default:
            activityMultiplier = 1.2;
        }

        double maintenanceCalories = bmr * activityMultiplier;

        // Adjust calories based on goal
        double targetCalories;
        switch (_goal) {
          case 'Lose Weight':
            targetCalories = maintenanceCalories - 500;
            break;
          case 'Gain Weight':
            targetCalories = maintenanceCalories + 500;
            break;
          default:
            targetCalories = maintenanceCalories;
        }

        // Calculate macronutrient goals
        Map<String, dynamic> macros = _calculateMacroTargets(targetCalories);

        // Calculate micronutrient goals
        Map<String, dynamic> micros = _calculateMicroTargets();

        // Prepare the complete nutrition targets
        Map<String, dynamic> nutritionTargets = {
          'calories': targetCalories.round(),
          'macros': macros,
          'micros': micros,
        };

        // Save to Firestore
        await _firestore.collection('users').doc(_auth.currentUser!.uid).set({
          'name': _name,
          'age': _age,
          'weight': _weight,
          'height': _height,
          'gender': _gender,
          'activityLevel': _activityLevel,
          'goal': _goal,
          'nutritionTargets': nutritionTargets,
          'setupComplete': true,
          'createdAt': FieldValue.serverTimestamp(),
          'accountSetup': true,
        });

        // Navigate to home page
        if (!mounted) return;
        context.go('/homepage');
      } catch (e) {
        showErrorMessage('', context);
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Map<String, dynamic> _calculateMacroTargets(double targetCalories) {
    // Calculate macronutrient targets
    double proteinGoal = _weight * 0.8; // 0.8g per pound of body weight
    double fatGoal = (targetCalories * 0.25) / 9; // 25% of calories from fat
    double carbGoal = (targetCalories - (proteinGoal * 4) - (fatGoal * 9)) / 4;

    // Calculate additional macro components
    double fiberGoal = 25.0; // Base recommendation
    if (_gender == 'Male' && _age <= 50) {
      fiberGoal = 38.0;
    } else if (_gender == 'Male') {
      fiberGoal = 30.0;
    } else if (_gender == 'Female' && _age <= 50) {
      fiberGoal = 25.0;
    } else {
      fiberGoal = 21.0;
    }

    return {
      'protein': proteinGoal.round(),
      'carbs': carbGoal.round(),
      'fat': fatGoal.round(),
      'cholesterol': 300, // mg per day
      'fiber': fiberGoal.round(),
      'sugar': (carbGoal * 0.1)
          .round(), // Limiting added sugars to 10% of carb intake
    };
  }

  Map<String, dynamic> _calculateMicroTargets() {
    // Calculate micronutrient targets based on age and gender
    // These are based on general RDA (Recommended Dietary Allowances)
    double calciumGoal;
    double ironGoal;
    double vitaminDGoal;

    // Calcium requirements (mg)
    if (_age <= 50) {
      calciumGoal = 1000;
    } else {
      calciumGoal = 1200;
    }

    // Iron requirements (mg)
    if (_gender == 'Female' && _age <= 50) {
      ironGoal = 18;
    } else {
      ironGoal = 8;
    }

    // Vitamin D requirements (IU)
    if (_age <= 70) {
      vitaminDGoal = 600;
    } else {
      vitaminDGoal = 800;
    }

    return {
      'calcium': calciumGoal.round(), // mg
      'iron': ironGoal.round(), // mg
      'potassium': 3500, // mg
      'vitaminD': vitaminDGoal.round(), // IU
      'sodium': 2300, // mg (upper limit)
    };
  }
}
