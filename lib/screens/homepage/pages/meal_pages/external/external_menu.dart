import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../models/food_entry.dart';

class ExternalMenu extends StatefulWidget {
  final Map<String, Map<String, List<FoodEntry>>>? menuModel;
  final Map<String, dynamic>? nutritionTargets;
  final String? label;

  const ExternalMenu({
    super.key,
    this.menuModel,
    this.nutritionTargets,
    this.label,
  });

  @override
  State<ExternalMenu> createState() => _ExternalMenuState();
}

class _ExternalMenuState extends State<ExternalMenu>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: widget.menuModel!.keys.length,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.label} Menu',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          controller: _tabController,
          isScrollable: true,
          tabs: widget.menuModel!.keys
              .map((category) => Tab(text: category))
              .toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: widget.menuModel!.keys.map((category) {
          return ListView.builder(
            itemCount: widget.menuModel![category]!.keys.length,
            itemBuilder: (context, index) {
              String subcategory =
                  widget.menuModel![category]!.keys.elementAt(index);
              return Card(
                margin: const EdgeInsets.all(8.0),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
                child: ExpansionTile(
                  shape: const Border(),
                  title: Text(
                    subcategory,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  children:
                      widget.menuModel![category]![subcategory]!.map((item) {
                    return ListTile(
                      title: Text(item.foodItem),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => _onItemSelected(context, item),
                    );
                  }).toList(),
                ),
              );
            },
          );
        }).toList(),
      ),
    );
  }

  Future<void> _onItemSelected(BuildContext context, FoodEntry item) async {
    final result = await context.push<List<FoodEntry>>(
      '/external-nutrition-info',
      extra: {
        'foodEntry': item,
        'nutritionTargets': widget.nutritionTargets,
      },
    );

    if (result != null && mounted) {
      // Store the current menu parameters
      final lastMenuParams = {
        'menuModel': widget.menuModel,
        'label': widget.label,
        'nutritionTargets': widget.nutritionTargets,
      };

      // Navigate to homepage with both the food entry and menu return data
      if (!context.mounted) return;
      context.pushReplacement('/homepage', extra: {
        'foodEntries': result,
        'showMenuReturn': true,
        'lastMenuParams': lastMenuParams,
      });
    }
  }
}
