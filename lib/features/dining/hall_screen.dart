import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/dining.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/food/meals.dart';
import '../../domain/time/day_key.dart';
import '../log/log_actions.dart';
import 'dining_providers.dart';
import 'item_sheet.dart';
import 'menu_body.dart';

/// A hall's menu for today, meal picked by the clock.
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
    final hall = ref
        .watch(hallsProvider)
        .valueOrNull
        ?.where((h) => h.slug == widget.slug)
        .firstOrNull;
    final name = hall?.name ?? menu.valueOrNull?.locationName ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CapScale(
              max: CapScale.headline,
              child: Text(
                name,
                style: CcType.headline.copyWith(fontSize: 26, color: c.ink),
              ),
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
        error: (e, _) => LoadError(
          what: 'this menu',
          error: e,
          onRetry: () => ref.invalidate(menuProvider((widget.slug, day))),
        ),
        data: (m) {
          if (m == null || m.meals.isEmpty) {
            return const EmptyState(
              title: 'No menu today',
              body: 'This hall is closed today.',
            );
          }
          final index = (_meal ?? autoMealIndex(m.meals, now)).clamp(
            0,
            m.meals.length - 1,
          );
          final meal = m.meals[index];
          return MenuBody(
            key: ValueKey('${m.location}-$index'),
            groups: [
              for (final s in meal.stations) (name: s.name, items: s.items),
            ],
            place: LogPlace(location: m.location, locationName: name),
            targets: hallTargets(m.meals, index, now),
            header: [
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
              if (!m.complete)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.lg + 4,
                      Space.md,
                      Space.lg,
                      0,
                    ),
                    child: Text(
                      'Some nutrition is still loading from Carolina Dining.',
                      style: CcType.caption.copyWith(color: c.inkMuted),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// The meal on now, else the next one, else the last.
int autoMealIndex(List<Meal> meals, DateTime now) {
  for (var i = 0; i < meals.length; i++) {
    if (meals[i].isOnAt(now)) return i;
  }
  for (var i = 0; i < meals.length; i++) {
    final s = meals[i].startsAt;
    if (s != null && s.isAfter(now)) return i;
  }
  return meals.length - 1;
}

/// Log into whatever meal is on now; plan into the selected meal when it's
/// still ahead, otherwise the hall's next meal today.
LogTargets hallTargets(List<Meal> meals, int selected, DateTime now) {
  final current = meals.where((m) => m.isOnAt(now)).firstOrNull;
  final logSlot = slotForLogging(current?.name, now);
  Meal? plan;
  final sel = meals[selected];
  if (sel.startsAt != null && sel.startsAt!.isAfter(now)) {
    plan = sel;
  } else {
    plan = meals
        .where((m) => m.startsAt != null && m.startsAt!.isAfter(now))
        .firstOrNull;
  }
  final planSlot = plan == null
      ? null
      : slotForLogging(plan.name, plan.startsAt!);
  return LogTargets(logSlot: logSlot, planSlot: planSlot);
}
