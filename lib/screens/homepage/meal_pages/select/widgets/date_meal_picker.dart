import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../../config/app_theme.dart';
import '../../../../../services/meal_plan_service.dart';

/// Result from the date/meal picker
class DateMealPickerResult {
  final DateTime date;
  final String? mealTime; // null for today/past, required for future
  final bool isFutureDate;

  const DateMealPickerResult({
    required this.date,
    this.mealTime,
    required this.isFutureDate,
  });
}

/// A bottom sheet widget for selecting date and meal time for food entries.
/// Returns [DateMealPickerResult] with selected date and optional meal time.
class DateMealPicker extends StatefulWidget {
  const DateMealPicker({super.key});

  /// Shows the picker and returns the result, or null if dismissed.
  static Future<DateMealPickerResult?> show(BuildContext context) {
    return showModalBottomSheet<DateMealPickerResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const DateMealPicker(),
    );
  }

  @override
  State<DateMealPicker> createState() => _DateMealPickerState();
}

class _DateMealPickerState extends State<DateMealPicker> {
  DateTime? _selectedDate;
  String? _selectedMealTime;
  bool _showMealTimeChips = false;

  DateTime get _today => DateTime.now();
  DateTime get _tomorrow =>
      DateTime(_today.year, _today.month, _today.day + 1);

  bool _isFutureDate(DateTime date) {
    final today = DateTime(_today.year, _today.month, _today.day);
    final target = DateTime(date.year, date.month, date.day);
    return target.isAfter(today);
  }

  bool _isToday(DateTime date) {
    return date.year == _today.year &&
        date.month == _today.month &&
        date.day == _today.day;
  }

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = date;
      _selectedMealTime = null;
      _showMealTimeChips = _isFutureDate(date);
    });
  }

  Future<void> _pickCustomDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _tomorrow,
      firstDate: DateTime(now.year, now.month, now.day - 6), // Up to 6 days ago
      lastDate: now.add(const Duration(days: 14)), // Up to 2 weeks ahead
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.carolinaBlue,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      _selectDate(picked);
    }
  }

  void _selectMealTime(String mealTime) {
    setState(() {
      _selectedMealTime = mealTime;
    });
  }

  void _confirm() {
    if (_selectedDate == null) return;

    // For future dates, meal time is required
    if (_isFutureDate(_selectedDate!) && _selectedMealTime == null) {
      return;
    }

    Navigator.pop(
      context,
      DateMealPickerResult(
        date: _selectedDate!,
        mealTime: _selectedMealTime,
        isFutureDate: _isFutureDate(_selectedDate!),
      ),
    );
  }

  bool get _canConfirm {
    if (_selectedDate == null) return false;
    if (_isFutureDate(_selectedDate!) && _selectedMealTime == null) {
      return false;
    }
    return true;
  }

  String _formatDate(DateTime date) {
    if (_isToday(date)) return 'Today';
    final tomorrow = _tomorrow;
    if (date.year == tomorrow.year &&
        date.month == tomorrow.month &&
        date.day == tomorrow.day) {
      return 'Tomorrow';
    }
    return DateFormat('E, MMM d').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Title
              const Text(
                'When do you want to add this?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 20),

              // Quick date buttons
              Row(
                children: [
                  Expanded(
                    child: _DateButton(
                      label: 'Today',
                      isSelected: _selectedDate != null && _isToday(_selectedDate!),
                      onTap: () => _selectDate(_today),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DateButton(
                      label: 'Tomorrow',
                      isSelected: _selectedDate != null &&
                          _selectedDate!.year == _tomorrow.year &&
                          _selectedDate!.month == _tomorrow.month &&
                          _selectedDate!.day == _tomorrow.day,
                      onTap: () => _selectDate(_tomorrow),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DateButton(
                      label: 'Pick Date',
                      icon: Icons.calendar_today,
                      isSelected: _selectedDate != null &&
                          !_isToday(_selectedDate!) &&
                          !(_selectedDate!.year == _tomorrow.year &&
                              _selectedDate!.month == _tomorrow.month &&
                              _selectedDate!.day == _tomorrow.day),
                      onTap: _pickCustomDate,
                    ),
                  ),
                ],
              ),

              // Show selected custom date
              if (_selectedDate != null &&
                  !_isToday(_selectedDate!) &&
                  !(_selectedDate!.year == _tomorrow.year &&
                      _selectedDate!.month == _tomorrow.month &&
                      _selectedDate!.day == _tomorrow.day)) ...[
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    _formatDate(_selectedDate!),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.carolinaBlue,
                    ),
                  ),
                ),
              ],

              // Meal time chips (only for future dates)
              if (_showMealTimeChips) ...[
                const SizedBox(height: 24),
                const Text(
                  'Select meal time:',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: MealPlanService.getMealsForDay(_selectedDate!)
                      .map((mealTime) => _MealTimeChip(
                            label: mealTime,
                            isSelected: _selectedMealTime == mealTime,
                            onTap: () => _selectMealTime(mealTime),
                          ))
                      .toList(),
                ),
              ],

              const SizedBox(height: 24),

              // Confirm button
              ElevatedButton(
                onPressed: _canConfirm ? _confirm : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.carolinaBlue,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey[300],
                  disabledForegroundColor: Colors.grey[500],
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: Text(
                  _canConfirm
                      ? (_isFutureDate(_selectedDate!)
                          ? 'Add to Meal Planner'
                          : 'Add to Food Log')
                      : 'Select Date${_showMealTimeChips ? ' & Meal' : ''}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _DateButton({
    required this.label,
    this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppTheme.carolinaBlue : Colors.grey[100],
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 18,
                  color: isSelected ? Colors.white : Colors.grey[700],
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : Colors.grey[700],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MealTimeChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _MealTimeChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppTheme.carolinaBlue : Colors.grey[100],
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: isSelected ? Colors.white : Colors.grey[700],
            ),
          ),
        ),
      ),
    );
  }
}
