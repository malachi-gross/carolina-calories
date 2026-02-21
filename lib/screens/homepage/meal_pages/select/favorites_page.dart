import 'package:carolina_calories/utils/void_methods/success_message.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/config/app_theme.dart';
import 'package:carolina_calories/services/favorites_service.dart';
import 'package:carolina_calories/services/food_log_service.dart';
import 'package:carolina_calories/services/meal_plan_service.dart';

import '../../../../utils/void_methods/error_message.dart';
import 'widgets/date_meal_picker.dart';

class FavoritesPage extends StatefulWidget {
  final Map<String, dynamic>? nutritionTargets;

  const FavoritesPage({
    super.key,
    required this.nutritionTargets,
  });

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FavoritesService>().loadFavorites();
    });
  }

  Future<void> _addManualFavoriteToLog(FoodEntry entry) async {
    // Show date/meal picker
    final result = await DateMealPicker.show(context);
    if (result == null || !mounted) return;

    try {
      if (result.isFutureDate) {
        // Add to meal planner
        final mealPlanService = context.read<MealPlanService>();
        final dateStr = DateFormat('yyyy-MM-dd').format(result.date);
        await mealPlanService.addMeal(dateStr, result.mealTime!, entry);

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Added to ${result.mealTime} on ${_formatDateForDisplay(result.date)}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
            backgroundColor: AppTheme.carolinaBlue,
            duration: const Duration(seconds: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        // Add to food log for the selected date
        final foodLogService = context.read<FoodLogService>();
        await foodLogService.addEntryForDate(entry, result.date);

        if (!mounted) return;
        showSuccessMessage('added-entry', context);
      }
    } catch (e) {
      if (!mounted) return;
      showErrorMessage('entry-add-failed', context);
    }
  }

  String _formatDateForDisplay(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final targetDate = DateTime(date.year, date.month, date.day);

    if (targetDate == today) {
      return 'Today';
    } else if (targetDate == tomorrow) {
      return 'Tomorrow';
    }
    return DateFormat('E, MMM d').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final favoritesService = context.watch<FavoritesService>();
    final isLoading = favoritesService.isLoading;
    final menuFavorites = favoritesService.menuFavorites;
    final manualFavorites = favoritesService.manualFavorites;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: isLoading
                ? const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  )
                : _buildContent(
                    menuFavorites, manualFavorites, favoritesService),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 200,
      floating: true,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        title: const Text(
          'Favorite Meals',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppTheme.carolinaBlue,
                AppTheme.carolinaBlue.withValues(alpha: 0.8),
              ],
            ),
          ),
          child: Center(
            child: Icon(
              Icons.restaurant_menu,
              size: 80,
              color: Colors.white.withValues(alpha: 0.3),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    List<FavoriteWithAvailability> menuFavorites,
    List<FoodEntry> manualFavorites,
    FavoritesService favoritesService,
  ) {
    // Handle completely empty state
    if (menuFavorites.isEmpty && manualFavorites.isEmpty) {
      return SliverFillRemaining(
        child: _buildEmptyState(),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          int sectionItemCount = 0;

          // Manual Favorites Section
          if (manualFavorites.isNotEmpty) {
            // Section header for Manual Favorites
            if (index == 0) {
              return _buildSectionHeader('My Custom Meals');
            }

            // Manual Favorites items
            if (index <= manualFavorites.length) {
              return _ManualFavoriteCard(
                favorite: manualFavorites[index - 1],
                onRemove: () => favoritesService
                    .removeManualFavorite(manualFavorites[index - 1]),
                onAdd: () =>
                    _addManualFavoriteToLog(manualFavorites[index - 1]),
              );
            }

            sectionItemCount = manualFavorites.length + 1;
          }

          // Menu Favorites Section
          if (menuFavorites.isNotEmpty) {
            // Section header for Menu Favorites
            if (index == sectionItemCount) {
              return _buildSectionHeader('Carolina Dining Favorites');
            }

            // Menu Favorites items
            if (index < sectionItemCount + menuFavorites.length + 1) {
              final favorite = menuFavorites[index - sectionItemCount - 1];
              return _MenuFavoriteCard(
                favorite: favorite,
                onRemove: () => favoritesService.removeMenuFavorite(favorite),
                isLoading: favoritesService
                    .isLoadingAvailability(favorite.foodEntry.foodItem),
              );
            }
          }

          // No more items
          return null;
        },
        childCount:
            (manualFavorites.isNotEmpty ? manualFavorites.length + 1 : 0) +
                (menuFavorites.isNotEmpty ? menuFavorites.length + 1 : 0),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppTheme.carolinaBlue,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.star_border,
          size: 100,
          color: Colors.grey[400],
        ),
        const SizedBox(height: 24),
        const Text(
          'No favorites yet!',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Star meals to add them here and\nsee when they\'ll be served next.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }
}

class _ManualFavoriteCard extends StatelessWidget {
  final FoodEntry favorite;
  final VoidCallback onRemove;
  final VoidCallback onAdd;

  const _ManualFavoriteCard({
    required this.favorite,
    required this.onRemove,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Row(
          children: [
            Expanded(
              child: Text(
                favorite.foodItem,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add_circle),
              color: AppTheme.carolinaBlue,
              onPressed: onAdd,
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Row(
              children: [
                _NutritionChip(
                  icon: Icons.local_fire_department,
                  label: '${favorite.calories} cal',
                  color: Colors.deepOrange,
                ),
                const SizedBox(width: 8),
                _NutritionChip(
                  icon: Icons.fitness_center,
                  label: '${favorite.protein}g protein',
                  color: Colors.green,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _NutritionChip(
                  icon: Icons.grain,
                  label: '${favorite.carbs}g carbs',
                  color: Colors.amber,
                ),
                const SizedBox(width: 8),
                _NutritionChip(
                  icon: Icons.opacity,
                  label: '${favorite.fat}g fat',
                  color: Colors.blue,
                ),
              ],
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.star),
          color: Colors.amber,
          onPressed: onRemove,
        ),
      ),
    );
  }
}

class _MenuFavoriteCard extends StatelessWidget {
  final FavoriteWithAvailability favorite;
  final VoidCallback onRemove;
  final bool isLoading;

  const _MenuFavoriteCard({
    required this.favorite,
    required this.onRemove,
    required this.isLoading,
  });

  String _formatDate(DateTime? date) {
    if (date == null) return 'Not scheduled';
    return DateFormat('E, MMM d').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final hasUpcoming =
        favorite.nextChaseDate != null || favorite.nextLenoirDate != null;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.all(16),
            title: Text(
              favorite.foodEntry.foodItem,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Row(
                  children: [
                    _NutritionChip(
                      icon: Icons.local_fire_department,
                      label: '${favorite.foodEntry.calories} cal',
                      color: Colors.deepOrange,
                    ),
                    const SizedBox(width: 8),
                    _NutritionChip(
                      icon: Icons.fitness_center,
                      label: '${favorite.foodEntry.protein}g protein',
                      color: Colors.green,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _NutritionChip(
                      icon: Icons.grain,
                      label: '${favorite.foodEntry.carbs}g carbs',
                      color: Colors.amber,
                    ),
                    const SizedBox(width: 8),
                    _NutritionChip(
                      icon: Icons.opacity,
                      label: '${favorite.foodEntry.fat}g fat',
                      color: Colors.blue,
                    ),
                  ],
                ),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.star),
              color: Colors.amber,
              onPressed: onRemove,
            ),
          ),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Text(
                    'Checking availability...',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                  SizedBox(width: 8),
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ],
              ),
            )
          else if (hasUpcoming) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Next Available At:',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (favorite.nextChaseDate != null)
                    _LocationAvailability(
                      location: 'Chase',
                      date: _formatDate(favorite.nextChaseDate),
                    ),
                  if (favorite.nextLenoirDate != null) ...[
                    if (favorite.nextChaseDate != null)
                      const SizedBox(height: 8),
                    _LocationAvailability(
                      location: 'Lenoir',
                      date: _formatDate(favorite.nextLenoirDate),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NutritionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _NutritionChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationAvailability extends StatelessWidget {
  final String location;
  final String date;

  const _LocationAvailability({
    required this.location,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.carolinaBlue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            location,
            style: const TextStyle(
              color: AppTheme.carolinaBlue,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          date,
          style: const TextStyle(
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}
