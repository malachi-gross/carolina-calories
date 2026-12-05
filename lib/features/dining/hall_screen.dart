import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/dining.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/food/dietary.dart';
import '../../domain/time/day_key.dart';
import 'dining_providers.dart';

/// A hall's menu for today. Logging, planning and the full item sheet are
/// built in the Dining step; this proves the data path and the components.
class HallScreen extends ConsumerStatefulWidget {
  const HallScreen({super.key, required this.slug});
  final String slug;

  @override
  ConsumerState<HallScreen> createState() => _HallScreenState();
}

class _HallScreenState extends ConsumerState<HallScreen> {
  int? _meal;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final day = ref.watch(todayProvider).valueOrNull ?? DayKey.today();
    final now = ref.watch(nowProvider).valueOrNull ?? DateTime.now();
    final menu = ref.watch(menuProvider((widget.slug, day)));
    final prefs = ref.watch(prefsProvider);
    final hall = ref
        .watch(hallsProvider)
        .valueOrNull
        ?.where((h) => h.slug == widget.slug)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hall?.name ?? menu.valueOrNull?.locationName ?? '',
              style: CcType.headline.copyWith(fontSize: 26, color: c.ink),
            ),
            if (hall != null)
              Row(
                children: [
                  StatusDiamond(hall.state.status, size: 10),
                  const SizedBox(width: 6),
                  Text(
                    hall.state.detail,
                    style: CcType.caption.copyWith(color: c.inkMuted),
                  ),
                ],
              ),
          ],
        ),
        toolbarHeight: 72,
      ),
      body: menu.when(
        loading: () => const Center(child: DiamondLoader()),
        error: (e, _) => EmptyState(title: 'Menu didn’t load', body: '$e'),
        data: (m) {
          if (m == null || m.meals.isEmpty) {
            return const EmptyState(
              title: 'No menu today',
              body: 'This hall is closed today.',
            );
          }
          final auto = _autoMeal(m, now);
          final index = (_meal ?? auto).clamp(0, m.meals.length - 1);
          final meal = m.meals[index];
          return CustomScrollView(
            slivers: [
              if (m.meals.length > 1)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.lg,
                      Space.sm,
                      Space.lg,
                      0,
                    ),
                    child: MealTabs(
                      meals: [for (final x in m.meals) x.name],
                      selected: index,
                      onSelected: (i) => setState(() => _meal = i),
                    ),
                  ),
                ),
              if (meal.stations.isEmpty)
                const SliverToBoxAdapter(
                  child: EmptyState(
                    title: 'No menu posted',
                    body: 'This spot is open but doesn’t publish its menu.',
                  ),
                ),
              for (final station in meal.stations)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                  sliver: SliverList.list(
                    children: [
                      SectionLabel(
                        station.name,
                        bullet: true,
                        trailing: '${station.items.length} items',
                      ),
                      CcCard(
                        children: [
                          for (final item in station.items)
                            ItemRow(
                              name: item.name,
                              calories: item.calories,
                              proteinG: item.proteinG,
                              tags: item.tags,
                              allergenHits: allergenHits(
                                item.allergens,
                                prefs.avoid,
                              ),
                              hideCalories: prefs.hideCalories,
                              onTap: () => _peek(context, item),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: Space.xxxl)),
            ],
          );
        },
      ),
    );
  }

  int _autoMeal(Menu m, DateTime now) {
    for (var i = 0; i < m.meals.length; i++) {
      if (m.meals[i].isOnAt(now)) return i;
    }
    for (var i = 0; i < m.meals.length; i++) {
      final s = m.meals[i].startsAt;
      if (s != null && s.isAfter(now)) return i;
    }
    return m.meals.length - 1;
  }

  void _peek(BuildContext context, MenuItem item) {
    final c = context.cc;
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.gutter,
            0,
            Space.gutter,
            Space.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.name, style: CcType.headline.copyWith(color: c.ink)),
              if (item.servingSize != null) ...[
                const SizedBox(height: Space.xs),
                Text(
                  item.servingSize!,
                  style: CcType.callout.copyWith(color: c.inkMuted),
                ),
              ],
              const SizedBox(height: Space.lg),
              MacroChips(
                calories: item.calories,
                proteinG: item.proteinG,
                carbsG: item.carbsG,
                fatG: item.fatG,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
