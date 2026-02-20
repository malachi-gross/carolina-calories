import 'package:flutter/material.dart';
import 'menu_models.dart';

/// Action bar with filter, quick add, and find item buttons.
class MenuActionBar extends StatelessWidget {
  final bool isMultiSelectMode;
  final int selectedCount;
  final VoidCallback onQuickAddToggle;
  final VoidCallback onFindMissingItem;
  final FilterState filterState;
  final VoidCallback onFilterTap;

  const MenuActionBar({
    super.key,
    required this.isMultiSelectMode,
    required this.selectedCount,
    required this.onQuickAddToggle,
    required this.onFindMissingItem,
    required this.filterState,
    required this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final hasActiveFilters = filterState.hasActiveFilters;
    final filterCount = filterState.activeFilterCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0),
      child: Row(
        children: [
          ActionChip(
            avatar: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.filter_list,
                  size: 18,
                  color: hasActiveFilters ? Colors.white : primaryColor,
                ),
                if (hasActiveFilters)
                  Positioned(
                    right: -6,
                    top: -6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$filterCount',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            label: Text(
              'Filter',
              style: TextStyle(
                color: hasActiveFilters ? Colors.white : primaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
            backgroundColor:
                hasActiveFilters ? primaryColor : Colors.transparent,
            side: BorderSide(color: primaryColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            onPressed: onFilterTap,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ActionChip(
              avatar: Icon(
                isMultiSelectMode ? Icons.check : Icons.playlist_add_check,
                size: 18,
                color: isMultiSelectMode ? Colors.white : primaryColor,
              ),
              label: Text(
                isMultiSelectMode && selectedCount > 0
                    ? 'Quick Add ($selectedCount selected)'
                    : 'Quick Add',
                style: TextStyle(
                  color: isMultiSelectMode ? Colors.white : primaryColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              backgroundColor:
                  isMultiSelectMode ? primaryColor : Colors.transparent,
              side: BorderSide(color: primaryColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              onPressed: onQuickAddToggle,
            ),
          ),
          const SizedBox(width: 8),
          if (isMultiSelectMode)
            ActionChip(
              avatar: const Icon(
                Icons.close,
                size: 18,
              ),
              label: const Text(
                'Done',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              side: BorderSide(color: Colors.grey[400]!),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              onPressed: onQuickAddToggle,
            )
          else
            ActionChip(
              avatar: Icon(
                Icons.history,
                size: 18,
                color: primaryColor,
              ),
              label: Text(
                'Find Item',
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              backgroundColor: Colors.transparent,
              side: BorderSide(color: primaryColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              onPressed: onFindMissingItem,
            ),
        ],
      ),
    );
  }
}
