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
  bool isLoadingMore = false;
  bool isLoadingAvailability = false;

  DailyLog? _dailyLog;

  // Cache for menu data
  final Map<String, MenuData> _menuCache = {};

  // Batch size for concurrent requests
  static const int _batchSize = 5;

  // Current number of days loaded
  int _daysLoaded = 7;

  @override
  void initState() {
    super.initState();
    _loadAllFavorites();
    _loadDailyLog();
  }

  Future<void> _loadAllFavorites() async {
    setState(() => isLoading = true);

    try {
      // Load manual favorites
      final manualSnapshot = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('manual_favorites')
          .get();

      // Load menu favorites
      final menuSnapshot = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('menu_favorites')
          .get();

      setState(() {
        manualFavorites = manualSnapshot.docs
            .map((doc) => FoodEntry.fromJson(doc.data()))
            .toList();

        menuFavorites = menuSnapshot.docs
            .map((doc) => FavoriteWithAvailability(
                foodEntry: FoodEntry.fromJson(doc.data())))
            .toList();

        isLoading = false;
        if (menuFavorites.isNotEmpty) {
          isLoadingAvailability = true;
        }
      });

      // Only load availability for menu favorites
      if (menuFavorites.isNotEmpty) {
        await _loadAvailability();
      }
    } catch (e) {
      debugPrint('Error loading favorites: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
          isLoadingAvailability = false;
        });
      }
    }
  }

  Future<void> _loadDailyLog() async {
    setState(() => isLoading = true);

    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final logDoc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .collection('logs')
          .doc(dateStr)
          .get();

      setState(() {
        _dailyLog =
            logDoc.exists ? DailyLog.fromJson(logDoc.data()!) : DailyLog();
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading daily log: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> _loadAvailability({bool loadMore = false}) async {
    if (loadMore) {
      setState(() => isLoadingMore = true);
    }

    try {
      // Get dates for the period we want to load
      final startDay = loadMore ? _daysLoaded : 0;
      final endDay = loadMore ? _daysLoaded + 7 : _daysLoaded;

      final dates = List.generate(endDay - startDay, (index) {
        final date = DateTime.now().add(Duration(days: index + startDay));
        return DateFormat('yyyy-MM-dd').format(date);
      });

      // Process dates in batches
      for (var i = 0; i < dates.length; i += _batchSize) {
        final batch = dates.sublist(
            i, i + _batchSize < dates.length ? i + _batchSize : dates.length);

        await Future.wait(
          batch
              .expand((date) => [
                    _fetchMenuForDate('chase', date),
                    _fetchMenuForDate('top-of-lenoir', date),
                  ])
              .toList(),
        );

        _updateAvailability(
          List.generate(_daysLoaded + batch.length, (index) {
            final date = DateTime.now().add(Duration(days: index));
            return DateFormat('yyyy-MM-dd').format(date);
          }),
          menuFavorites.map((f) => f.foodEntry).toList(),
        );
      }

      if (loadMore) {
        _daysLoaded += 7;
      }
    } catch (e) {
      debugPrint('Error loading availability: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoadingMore = false;
          isLoadingAvailability = false;
        });
      }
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

      // Update Firestore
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
    return Stack(
      children: [
        Scaffold(
          body: CustomScrollView(
            physics: isLoadingAvailability
                ? const NeverScrollableScrollPhysics()
                : const AlwaysScrollableScrollPhysics(),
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
        ),
        if (isLoadingAvailability) _buildLoadingOverlay(),
      ],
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
    if (menuFavorites.isEmpty && manualFavorites.isEmpty) {
      return SliverFillRemaining(
        child: _buildEmptyState(),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          if (index == 0 && manualFavorites.isNotEmpty) {
            return _buildSectionHeader('My Custom Meals');
          }

          final manualIndex = index - 1;
          if (manualIndex <= manualFavorites.length) {
            if (manualIndex == manualFavorites.length) {
              if (menuFavorites.isNotEmpty) {
                return _buildSectionHeader('Carolina Dining Favorites');
              }
              return null;
            }
            return _ManualFavoriteCard(
              favorite: manualFavorites[manualIndex],
              onRemove: () =>
                  _removeManualFavorite(manualFavorites[manualIndex]),
              onAdd: () => _addManualFavorite(manualFavorites[manualIndex]),
            );
          }

          final menuIndex = manualIndex - manualFavorites.length - 1;
          if (menuIndex < menuFavorites.length) {
            return _MenuFavoriteCard(
              favorite: menuFavorites[menuIndex],
              onRemove: () => _removeMenuFavorite(menuFavorites[menuIndex]),
            );
          }

          if (menuIndex == menuFavorites.length) {
            return _buildLoadMoreButton();
          }

          return null;
        },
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

  Widget _buildLoadMoreButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: isLoadingMore
            ? const CircularProgressIndicator()
            : TextButton.icon(
                onPressed: () => _loadAvailability(loadMore: true),
                icon: const Icon(Icons.calendar_today),
                label: const Text('Load More Dates'),
              ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.3),
      child: const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text(
                  'Loading availability...',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<MenuData> _fetchMenuForDate(String location, String date) async {
    final cacheKey = '$location-$date';
    if (_menuCache.containsKey(cacheKey)) {
      return _menuCache[cacheKey]!;
    }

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

        final menuData = MenuData(location: location, date: date, items: items);
        _menuCache[cacheKey] = menuData;
        return menuData;
      }

      final emptyMenu = MenuData(location: location, date: date, items: []);
      _menuCache[cacheKey] = emptyMenu;
      return emptyMenu;
    } catch (e) {
      debugPrint('Error fetching menu for $location on $date: $e');
      return MenuData(location: location, date: date, items: []);
    }
  }

  void _updateAvailability(List<String> dates, List<FoodEntry> favoriteFoods) {
    final updatedFavorites = favoriteFoods.map((favorite) {
      DateTime? nextChaseDate;
      DateTime? nextLenoirDate;
      final foodItemLower = favorite.foodItem.toLowerCase();

      for (var date in dates) {
        final chaseKey = 'chase-$date';
        final lenoirKey = 'top-of-lenoir-$date';

        if (nextChaseDate == null &&
            _menuCache[chaseKey]?.items.contains(foodItemLower) == true) {
          nextChaseDate = DateFormat('yyyy-MM-dd').parse(date);
        }
        if (nextLenoirDate == null &&
            _menuCache[lenoirKey]?.items.contains(foodItemLower) == true) {
          nextLenoirDate = DateFormat('yyyy-MM-dd').parse(date);
        }
      }

      return FavoriteWithAvailability(
        foodEntry: favorite,
        nextChaseDate: nextChaseDate,
        nextLenoirDate: nextLenoirDate,
      );
    }).toList();

    if (mounted) {
      setState(() => menuFavorites = updatedFavorites);
    }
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
            Text(
              favorite.foodItem,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 8),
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
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.star),
              color: Colors.amber,
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuFavoriteCard extends StatelessWidget {
  final FavoriteWithAvailability favorite;
  final VoidCallback onRemove;

  const _MenuFavoriteCard({
    required this.favorite,
    required this.onRemove,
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
          if (hasUpcoming) ...[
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
