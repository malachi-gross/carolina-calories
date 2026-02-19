import 'package:flutter/material.dart';
import '../../../../../models/food_entry.dart';
import '../../../../main_shell.dart';
import 'external_nutrition_info.dart';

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
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  List<SearchResult> _suggestions = [];
  bool _showSuggestions = false;
  String _searchQuery = '';
  bool _isMultiSelectMode = false;
  final Set<FoodEntry> _selectedItems = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: widget.menuModel!.keys.length,
      vsync: this,
    );
    _searchController.addListener(_onSearchChanged);
    _focusNode.addListener(() {
      setState(() {
        _showSuggestions = _focusNode.hasFocus && _suggestions.isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _suggestions = [];
      } else {
        _suggestions = _getAllItems()
            .where(
                (item) => item.foodEntry.foodItem.toLowerCase().contains(query))
            .toList();
      }
      _showSuggestions = _focusNode.hasFocus && _suggestions.isNotEmpty;
    });
  }

  List<SearchResult> _getAllItems() {
    final allItems = <SearchResult>[];
    widget.menuModel!.forEach((category, subcategories) {
      subcategories.forEach((subcategory, items) {
        for (var item in items) {
          allItems.add(SearchResult(
            category: category,
            subcategory: subcategory,
            foodEntry: item,
          ));
        }
      });
    });
    return allItems;
  }

  bool _itemMatchesSearch(FoodEntry item) {
    return _searchQuery.isEmpty ||
        item.foodItem.toLowerCase().contains(_searchQuery.toLowerCase());
  }

  void _toggleMultiSelectMode() {
    setState(() {
      _isMultiSelectMode = !_isMultiSelectMode;
      if (!_isMultiSelectMode) {
        _selectedItems.clear();
      }
    });
  }

  void _toggleItemSelection(FoodEntry item) {
    setState(() {
      if (_selectedItems.contains(item)) {
        _selectedItems.remove(item);
      } else {
        _selectedItems.add(item);
      }
    });
  }

  Future<void> _addSelectedItems(BuildContext context) async {
    if (_selectedItems.isEmpty) return;

    final lastMenuParams = {
      'menuModel': widget.menuModel,
      'label': widget.label,
      'nutritionTargets': widget.nutritionTargets,
    };

    if (!context.mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MainShell(
          navigationArgs: {
            'foodEntries': _selectedItems.toList(),
            'showMenuReturn': true,
            'lastMenuParams': lastMenuParams,
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.label} Menu',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(_isMultiSelectMode ? Icons.check : Icons.checklist),
            onPressed: _toggleMultiSelectMode,
            tooltip: 'Toggle multi-select mode',
          ),
        ],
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
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Stack(
                children: [
                  TextField(
                    controller: _searchController,
                    focusNode: _focusNode,
                    decoration: InputDecoration(
                      hintText: 'Search items...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _suggestions = [];
                                  _showSuggestions = false;
                                });
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      filled: true,
                      fillColor: Theme.of(context).cardColor,
                    ),
                  ),
                  if (_showSuggestions)
                    Positioned(
                      top: 60,
                      left: 0,
                      right: 0,
                      child: Card(
                        elevation: 8,
                        child: ListView.builder(
                          shrinkWrap: true,
                          physics: const ClampingScrollPhysics(),
                          itemCount: _suggestions.length,
                          itemBuilder: (context, index) {
                            final suggestion = _suggestions[index];
                            return ListTile(
                              title: Text(suggestion.foodEntry.foodItem),
                              subtitle: Text(
                                  '${suggestion.category} - ${suggestion.subcategory}'),
                              onTap: () {
                                _searchController.text =
                                    suggestion.foodEntry.foodItem;
                                if (_isMultiSelectMode) {
                                  _toggleItemSelection(suggestion.foodEntry);
                                } else {
                                  _onItemSelected(
                                      context, suggestion.foodEntry);
                                }
                                setState(() {
                                  _showSuggestions = false;
                                });
                                _focusNode.unfocus();
                              },
                              trailing: _isMultiSelectMode
                                  ? Checkbox(
                                      value: _selectedItems
                                          .contains(suggestion.foodEntry),
                                      onChanged: (_) => _toggleItemSelection(
                                          suggestion.foodEntry),
                                    )
                                  : const Icon(Icons.arrow_forward_ios,
                                      size: 16),
                            );
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: widget.menuModel!.keys.map((category) {
                  return ListView.builder(
                    itemCount: widget.menuModel![category]!.keys.length,
                    itemBuilder: (context, index) {
                      String subcategory =
                          widget.menuModel![category]!.keys.elementAt(index);
                      List<FoodEntry> filteredItems = widget
                          .menuModel![category]![subcategory]!
                          .where(_itemMatchesSearch)
                          .toList();

                      if (filteredItems.isEmpty && _searchQuery.isNotEmpty) {
                        return const SizedBox.shrink();
                      }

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
                          initiallyExpanded: _searchQuery.isNotEmpty,
                          children: filteredItems.map((item) {
                            return ListTile(
                              title: Text(item.foodItem),
                              trailing: _isMultiSelectMode
                                  ? Checkbox(
                                      value: _selectedItems.contains(item),
                                      onChanged: (_) =>
                                          _toggleItemSelection(item),
                                    )
                                  : const Icon(Icons.arrow_forward_ios,
                                      size: 16),
                              onTap: () => _isMultiSelectMode
                                  ? _toggleItemSelection(item)
                                  : _onItemSelected(context, item),
                            );
                          }).toList(),
                        ),
                      );
                    },
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: (!_isMultiSelectMode || _selectedItems.isEmpty)
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _addSelectedItems(context),
              label: Text('Add ${_selectedItems.length} items'),
              icon: const Icon(Icons.add),
            ),
    );
  }

  Future<void> _onItemSelected(BuildContext context, FoodEntry item) async {
    final result = await Navigator.push<List<FoodEntry>>(
      context,
      MaterialPageRoute(
        builder: (_) => ExternalNutritionInfo(
          foodEntry: item,
          nutritionTargets: widget.nutritionTargets,
        ),
      ),
    );

    if (result != null && mounted) {
      final lastMenuParams = {
        'menuModel': widget.menuModel,
        'label': widget.label,
        'nutritionTargets': widget.nutritionTargets,
      };

      if (!context.mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MainShell(
            navigationArgs: {
              'foodEntries': result,
              'showMenuReturn': true,
              'lastMenuParams': lastMenuParams,
            },
          ),
        ),
      );
    }
  }
}

class SearchResult {
  final String category;
  final String subcategory;
  final FoodEntry foodEntry;

  SearchResult({
    required this.category,
    required this.subcategory,
    required this.foodEntry,
  });
}
