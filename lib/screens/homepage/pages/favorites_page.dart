import 'package:carolina_calories/utils/void_methods/success_message.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html;
import 'package:intl/intl.dart';
import 'package:carolina_calories/models/food_entry.dart';
import 'package:carolina_calories/config/app_theme.dart';

import '../../../models/daily_log.dart';
import '../../../utils/void_methods/error_message.dart';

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
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<FavoriteWithAvailability> menuFavorites = [];
  List<FoodEntry> manualFavorites = [];

  bool isLoading = true;
  DailyLog? _dailyLog;

  // Cache for menu data
  final Map<String, MenuData> _menuCache = {};
  final Map<String, Future<MenuData>> _pendingMenuFetches = {};

  // Track loading state for each favorite item
  final Map<String, bool> _isLoadingAvailability = {};

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    try {
      await Future.wait([
        _loadFavorites(),
        _loadDailyLog(),
      ]);

      // Start loading availability for each menu favorite
      for (var favorite in menuFavorites) {
        _loadAvailabilityForItem(favorite.foodEntry);
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _loadFavorites() async {
    final manualSnapshot = await _firestore
        .collection('users')
        .doc(_auth.currentUser!.uid)
        .collection('manual_favorites')
        .get();

    final menuSnapshot = await _firestore
        .collection('users')
        .doc(_auth.currentUser!.uid)
        .collection('menu_favorites')
        .get();

    if (mounted) {
      setState(() {
        manualFavorites = manualSnapshot.docs
            .map((doc) => FoodEntry.fromJson(doc.data()))
            .toList();

        menuFavorites = menuSnapshot.docs
            .map((doc) => FavoriteWithAvailability(
                foodEntry: FoodEntry.fromJson(doc.data())))
            .toList();
      });
    }
  }

  Future<void> _loadDailyLog() async {
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final logDoc = await _firestore
        .collection('users')
        .doc(_auth.currentUser!.uid)
        .collection('logs')
        .doc(dateStr)
        .get();

    if (mounted) {
      setState(() {
        _dailyLog =
            logDoc.exists ? DailyLog.fromJson(logDoc.data()!) : DailyLog();
      });
    }
  }

  Future<void> _loadAvailabilityForItem(FoodEntry foodEntry) async {
    if (!mounted) return;

    setState(() {
      _isLoadingAvailability[foodEntry.foodItem] = true;
    });

    try {
      // Get next 7 days of dates
      final dates = List.generate(7, (index) {
        final date = DateTime.now().add(Duration(days: index));
        return DateFormat('yyyy-MM-dd').format(date);
      });

      DateTime? nextChaseDate;
      DateTime? nextLenoirDate;
      final foodItemLower = foodEntry.foodItem.toLowerCase();

      for (var date in dates) {
        if (nextChaseDate == null) {
          final chaseMenu = await _fetchMenuForDate('chase', date);
          if (chaseMenu.items.contains(foodItemLower)) {
            nextChaseDate = DateFormat('yyyy-MM-dd').parse(date);
          }
        }

        if (nextLenoirDate == null) {
          final lenoirMenu = await _fetchMenuForDate('top-of-lenoir', date);
          if (lenoirMenu.items.contains(foodItemLower)) {
            nextLenoirDate = DateFormat('yyyy-MM-dd').parse(date);
          }
        }

        if (nextChaseDate != null && nextLenoirDate != null) break;
      }

      if (mounted) {
        setState(() {
          final index = menuFavorites
              .indexWhere((f) => f.foodEntry.foodItem == foodEntry.foodItem);
          if (index != -1) {
            menuFavorites[index] = FavoriteWithAvailability(
              foodEntry: foodEntry,
              nextChaseDate: nextChaseDate,
              nextLenoirDate: nextLenoirDate,
            );
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingAvailability[foodEntry.foodItem] = false;
        });
      }
    }
  }

  Future<MenuData> _fetchMenuForDate(String location, String date) async {
    final cacheKey = '$location-$date';

    // Return cached data if available
    if (_menuCache.containsKey(cacheKey)) {
      return _menuCache[cacheKey]!;
    }

    // Return pending fetch if one exists
    if (_pendingMenuFetches.containsKey(cacheKey)) {
      return _pendingMenuFetches[cacheKey]!;
    }

    // Create new fetch
    final future = _fetchMenuFromNetwork(location, date);
    _pendingMenuFetches[cacheKey] = future;

    try {
      final result = await future;
      _menuCache[cacheKey] = result;
      _pendingMenuFetches.remove(cacheKey);
      return result;
    } catch (e) {
      _pendingMenuFetches.remove(cacheKey);
      rethrow;
    }
  }

  Future<MenuData> _fetchMenuFromNetwork(String location, String date) async {
    try {
      final response = await http.get(
        Uri.parse('https://dining.unc.edu/locations/$location/?date=$date'),
      );

      if (response.statusCode == 200) {
        final document = html.parse(response.body);
        final items = document
            .querySelectorAll('li.menu-item-li a')
            .map((e) => e.text.trim().toLowerCase())
            .toList();

        return MenuData(location: location, date: date, items: items);
      }

      return MenuData(location: location, date: date, items: []);
    } catch (e) {
      debugPrint('Error fetching menu for $location on $date: $e');
      return MenuData(location: location, date: date, items: []);
    }
  }

  Future<void> _removeMenuFavorite(FavoriteWithAvailability favorite) async {
    try {
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('menu_favorites')
          .doc(favorite.foodEntry.foodItem)
          .delete();

      setState(() {
        menuFavorites.removeWhere(
            (item) => item.foodEntry.foodItem == favorite.foodEntry.foodItem);
      });
    } catch (e) {
      debugPrint('Error removing menu favorite: $e');
    }
  }

  Future<void> _removeManualFavorite(FoodEntry favorite) async {
    try {
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('manual_favorites')
          .doc(favorite.foodItem)
          .delete();

      setState(() {
        manualFavorites
            .removeWhere((item) => item.foodItem == favorite.foodItem);
      });
    } catch (e) {
      debugPrint('Error removing manual favorite: $e');
    }
  }

  Future<void> _addManualFavorite(FoodEntry entry) async {
    try {
      setState(() {
        _dailyLog!.entries.add(entry);
      });

      final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(dateStr)
          .set(_dailyLog!.toJson());

      if (!mounted) return;
      showSuccessMessage('added-entry', context);
    } catch (e) {
      if (!mounted) return;
      showErrorMessage('Failed to add item', context);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                : _buildContent(),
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
                AppTheme.carolinaBlue.withOpacity(0.8),
              ],
            ),
          ),
          child: Center(
            child: Icon(
              Icons.restaurant_menu,
              size: 80,
              color: Colors.white.withOpacity(0.3),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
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
                onRemove: () =>
                    _removeManualFavorite(manualFavorites[index - 1]),
                onAdd: () => _addManualFavorite(manualFavorites[index - 1]),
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
              return _MenuFavoriteCard(
                favorite: menuFavorites[index - sectionItemCount - 1],
                onRemove: () => _removeMenuFavorite(
                    menuFavorites[index - sectionItemCount - 1]),
                isLoading: _isLoadingAvailability[
                        menuFavorites[index - sectionItemCount - 1]
                            .foodEntry
                            .foodItem] ??
                    false,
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
        color: color.withOpacity(0.1),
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
            color: AppTheme.carolinaBlue.withOpacity(0.1),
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

class MenuData {
  final String location;
  final String date;
  final List<String> items;

  MenuData({
    required this.location,
    required this.date,
    required this.items,
  });
}

class FavoriteWithAvailability {
  final FoodEntry foodEntry;
  final DateTime? nextChaseDate;
  final DateTime? nextLenoirDate;

  FavoriteWithAvailability({
    required this.foodEntry,
    this.nextChaseDate,
    this.nextLenoirDate,
  });
}
