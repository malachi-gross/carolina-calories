import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/router.dart';
import '../../data/models/dining.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/device.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/dining/hours.dart';
import '../../domain/dining/places.dart';
import '../../domain/food/meals.dart';
import '../../domain/picks/smart_picks.dart';
import '../../domain/time/day_key.dart';
import '../log/log_actions.dart';
import 'chain_screen.dart';
import 'dining_providers.dart';
import 'item_sheet.dart';
import 'location_hints.dart';

class DiningScreen extends ConsumerWidget {
  const DiningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cc;
    final now = ref.watch(nowProvider).valueOrNull ?? DateTime.now();
    final halls = ref.watch(hallsProvider);
    final picks = ref.watch(picksProvider);
    final reference = ref.watch(picksReferenceProvider);
    final prefs = ref.watch(prefsProvider);
    final hideCalories = prefs.hideCalories;
    final here =
        ref.watch(hereProvider).valueOrNull ?? const HereState.checking();
    final local = CampusTime.local(now);
    final day = ref.watch(todayProvider).valueOrNull ?? DayKey.today();
    // Only say "offline" once the cache has been the answer for a moment.
    final offline = ref.watch(diningOfflineProvider(day)).valueOrNull ?? false;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: halls.when(
          loading: () => const Center(child: DiamondLoader()),
          error: (e, _) => LoadError(
            what: 'menus',
            error: e,
            onRetry: () {
              final day = ref.read(todayProvider).valueOrNull ?? DayKey.today();
              ref
                ..invalidate(hoursProvider(day))
                ..invalidate(menusProvider(day));
            },
          ),
          data: (list) {
            final open = list.where((h) => h.state.status.index <= 1).toList();
            final later = list
                .where((h) => h.state.status == HallStatus.later)
                .toList();
            // Name the meal from a dining hall, not a café's generic "Open".
            final meal = open
                .map((h) => h.state.current?.name)
                .whereType<String>()
                .where((n) => n.toLowerCase() != 'open')
                .firstOrNull;
            final next = later
                .map((h) => h.state.next)
                .whereType<OpenPeriod>()
                .where((p) => p.name.toLowerCase() != 'open')
                .firstOrNull;
            final headline = meal != null
                ? '$meal is on.'
                : open.isNotEmpty
                ? 'Dining is open.'
                : next != null
                ? '${next.name} at ${clockOf(next.startsAt)}.'
                : 'Halls are closed.';

            final buildings = groupByBuilding(list);
            final closed = [
              for (final b in buildings)
                if (b.closedNow) b,
            ];

            return ListView(
              padding: const EdgeInsets.only(bottom: Space.xxxl),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.gutter,
                    Space.lg,
                    Space.gutter,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat(
                          'EEEE · MMM d · h:mm a',
                        ).format(local).toUpperCase(),
                        style: CcType.label.copyWith(color: c.inkMuted),
                      ),
                      const SizedBox(height: 6),
                      CapScale(
                        max: CapScale.headline,
                        child: Text(
                          headline,
                          style: CcType.headline.copyWith(
                            fontSize: 34,
                            color: c.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (here.place case final place?)
                  if (list.where((h) => h.slug == place.slug).firstOrNull
                      case final hall?)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Space.gutter,
                        Space.lg,
                        Space.gutter,
                        0,
                      ),
                      child: HereCard(place: place, hall: hall, now: now),
                    ),
                if (picks.plates.isNotEmpty || picks.items.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.gutter,
                      Space.xl,
                      Space.gutter,
                      Space.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Picks for you',
                          style: CcType.title.copyWith(color: c.ink),
                        ),
                        const SizedBox(height: Space.xs),
                        Text(
                          reference.caption(hideCalories: hideCalories),
                          key: const Key('picks-caption'),
                          style: CcType.caption.copyWith(color: c.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    // Taller as text grows: about 120 of the card's 248 is
                    // text, which scales with the system size.
                    height:
                        248 +
                        120 * (MediaQuery.textScalerOf(context).scale(1) - 1),
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.gutter,
                      ),
                      children: [
                        for (final p in picks.plates)
                          _PickCard.plate(
                            p,
                            list,
                            reference: reference,
                            now: now,
                            hideCalories: hideCalories,
                          ),
                        for (final s in picks.items.take(5))
                          _PickCard.item(
                            s,
                            list,
                            reference: reference,
                            now: now,
                            hideCalories: hideCalories,
                          ),
                      ],
                    ),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (list.isEmpty && offline)
                        EmptyState(
                          title: 'You’re offline',
                          body:
                              'Menus will show once you’re connected. '
                              'Anything you log is saved on this '
                              '${deviceNoun(context)} and syncs later.',
                        )
                      else if (list.isEmpty)
                        const EmptyState(
                          title: 'No menus yet today',
                          body: 'Menus sync each morning. Check back soon.',
                        )
                      else if (offline)
                        const _OfflineNote(),
                      for (final b in buildings)
                        if (!b.closedNow) ...[
                          SectionLabel(b.name),
                          CcCard(
                            children: [for (final h in b.places) PlaceRow(h)],
                          ),
                        ],
                      if (closed.isNotEmpty) ClosedBuildings(closed),
                      if (!prefs.locationHints)
                        const LocationOptIn()
                      else if (here.blocked)
                        LocationBlocked(here.status),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

String clockOf(DateTime t) => formatClock(CampusTime.local(t));

/// A place on Dining: status, name, hours; opens its menu when it has one.
class PlaceRow extends StatelessWidget {
  const PlaceRow(this.place, {super.key});
  final HallSummary place;

  @override
  Widget build(BuildContext context) {
    final h = place;
    return HallRow(
      key: ValueKey('place-${h.slug}'),
      name: h.rowName,
      status: h.state.status,
      detail: placeDetail(h),
      onTap: !h.hasMenu
          ? null
          : h.chain != null
          ? () => context.go(Routes.chain(h.slug))
          : () => context.go(Routes.hall(h.slug)),
    );
  }
}

/// Buildings with nothing open, one line each under "Closed now": status
/// diamond, name, when it next opens. Tap one to see its places.
class ClosedBuildings extends StatefulWidget {
  const ClosedBuildings(this.buildings, {super.key});
  final List<Building> buildings;

  @override
  State<ClosedBuildings> createState() => _ClosedBuildingsState();
}

class _ClosedBuildingsState extends State<ClosedBuildings> {
  final _open = <String>{};

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Closed now'),
        CcCard(
          children: [
            for (final b in widget.buildings)
              CollapsibleSection(
                key: ValueKey('building-${b.name}'),
                title: b.name,
                titleStyle: CcType.subtitle.copyWith(color: c.ink),
                leading: StatusDiamond(b.status, size: 12),
                trailing: b.closedNote,
                expanded: _open.contains(b.name),
                onToggle: () => setState(() {
                  if (!_open.remove(b.name)) _open.add(b.name);
                }),
                children: [for (final h in b.places) PlaceRow(h)],
              ),
          ],
        ),
      ],
    );
  }
}

/// A place's row caption: its hours, then what kind of menu it has.
/// "Dinner until 8:00 · 6 stations", "Open until 4:00 · Same menu every day
/// · Estimated nutrition".
String placeDetail(HallSummary h) {
  final chain = h.chain;
  return [
    h.detail,
    if (chain == null && h.state.status.index <= 1 && h.stationCount != null)
      '${h.stationCount} stations',
    if (chain != null) 'Same menu every day',
    if (chain != null && NutritionTrust.of(chain) != NutritionTrust.official)
      NutritionTrust.of(chain).label(chain),
  ].join(' · ');
}

MenuItem _asMenuItem(PickCandidate c) => MenuItem(
  id: c.id,
  name: c.name,
  calories: c.calories,
  proteinG: c.proteinG,
  carbsG: c.carbsG,
  fatG: c.fatG,
  tags: c.tags,
  allergens: c.allergens,
);

/// Log into the meal on now at [hall]; plan into the hall's meal for the
/// picks (the current one, or the next when it hasn't started).
LogTargets _pickTargets(HallSummary? hall, DateTime now) {
  final meals = hall?.menu?.meals ?? const <Meal>[];
  final current = meals.where((m) => m.isOnAt(now)).firstOrNull;
  final meal = hall?.mealAt(now);
  return LogTargets(
    logSlot: slotForLogging(current?.name, now),
    planSlot: meal == null
        ? null
        : slotForLogging(meal.name, meal.startsAt ?? now),
  );
}

class _PickCard extends ConsumerWidget {
  const _PickCard({
    required this.overline,
    required this.title,
    required this.subtitle,
    required this.items,
    required this.hall,
    required this.reference,
    required this.now,
    required this.hideCalories,
    required this.isPlate,
  });

  factory _PickCard.plate(
    Plate p,
    List<HallSummary> halls, {
    required MealReference reference,
    required DateTime now,
    required bool hideCalories,
  }) {
    final hall = halls.where((h) => h.slug == p.location).firstOrNull;
    return _PickCard(
      overline: 'Plate · ${hall?.name ?? p.location}',
      title: p.items.map((i) => i.name).join(', '),
      subtitle: '${p.items.length} items · ${p.items.first.station}',
      items: p.items,
      hall: hall,
      reference: reference,
      now: now,
      hideCalories: hideCalories,
      isPlate: true,
    );
  }

  factory _PickCard.item(
    ScoredPick s,
    List<HallSummary> halls, {
    required MealReference reference,
    required DateTime now,
    required bool hideCalories,
  }) => _PickCard(
    overline: s.item.locationName ?? s.item.location,
    title: s.item.name,
    subtitle: s.item.station,
    items: [s.item],
    hall: halls.where((h) => h.slug == s.item.location).firstOrNull,
    reference: reference,
    now: now,
    hideCalories: hideCalories,
    isPlate: false,
  );

  final String overline, title, subtitle;
  final List<PickCandidate> items;
  final HallSummary? hall;
  final DateTime now;
  final bool isPlate;

  /// A typical meal for this person; the mini meter fills against it.
  final MealReference reference;
  final bool hideCalories;

  /// "About 60% of a typical lunch's calories, 80% of its protein."
  String _meterLabel(double? kcal, double? protein) {
    String pct(double v, double of) => '${(v / of * 100).round()}%';
    final meal = 'a typical ${reference.slot.label.toLowerCase()}';
    return [
      if (kcal != null) '${pct(kcal, reference.kcal)} of $meal’s calories',
      if (protein != null) '${pct(protein, reference.proteinG)} of its protein',
    ].join(', ');
  }

  double? _sum(double? Function(PickCandidate) f) {
    final vs = items.map(f).toList();
    return vs.any((v) => v == null)
        ? null
        : vs.fold<double>(0, (a, v) => a + v!);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cc;
    final calories = _sum((i) => i.energy);
    final proteinG = _sum((i) => i.proteinG);
    final carbsG = _sum((i) => i.carbsG);
    final fatG = _sum((i) => i.fatG);
    final targets = _pickTargets(hall, now);
    final place = LogPlace(
      location: items.first.location,
      locationName: hall?.name ?? items.first.locationName ?? '',
    );
    final portions = [
      for (final i in items) (item: _asMenuItem(i), servings: 1.0),
    ];

    final card = Container(
      width: 262,
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: Corners.mdAll,
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  overline.toUpperCase(),
                  style: CcType.label.copyWith(color: c.accentText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DiamondMeter(
                size: 30,
                showLabels: false,
                semanticLabel: _meterLabel(
                  hideCalories ? null : calories,
                  proteinG,
                ),
                segments: [
                  MeterSegment(
                    fraction: hideCalories || calories == null
                        ? null
                        : calories / reference.kcal,
                    color: c.kcal,
                  ),
                  MeterSegment(
                    fraction: proteinG == null
                        ? null
                        : proteinG / reference.proteinG,
                    color: c.protein,
                  ),
                  MeterSegment(
                    fraction: carbsG == null ? null : carbsG / reference.carbsG,
                    color: c.carbs,
                  ),
                  MeterSegment(
                    fraction: fatG == null ? null : fatG / reference.fatG,
                    color: c.fat,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          Text(
            title,
            style: CcType.title.copyWith(fontSize: 18, color: c.ink),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: Space.xs),
          Text(
            subtitle,
            style: CcType.caption.copyWith(color: c.inkMuted),
            maxLines: 1,
          ),
          const Spacer(),
          MacroChips(
            calories: calories,
            proteinG: proteinG,
            hideCalories: hideCalories,
            compact: true,
          ),
          const SizedBox(height: Space.md),
          Row(
            children: [
              if (targets.planSlot != null) ...[
                Expanded(
                  child: OutlinedButton(
                    style: _small,
                    onPressed: () => logWithUndo(
                      context,
                      ref,
                      portions,
                      slot: targets.planSlot!,
                      planned: true,
                      place: place,
                    ),
                    child: const _OneLine('Plan'),
                  ),
                ),
                const SizedBox(width: Space.sm),
              ],
              Expanded(
                child: FilledButton(
                  style: _small,
                  onPressed: () => logWithUndo(
                    context,
                    ref,
                    portions,
                    slot: targets.logSlot,
                    planned: false,
                    place: place,
                  ),
                  child: _OneLine(isPlate ? 'Log plate' : 'Log'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(right: Space.md),
      child: isPlate
          ? card
          : GestureDetector(
              onTap: () => showItemSheet(
                context,
                item: _asMenuItem(items.single),
                place: place,
                targets: targets,
                station: items.single.station,
              ),
              child: card,
            ),
    );
  }

  static final _small = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8)),
    textStyle: WidgetStatePropertyAll(CcType.button.copyWith(fontSize: 14)),
  );
}

/// "You're at Chase": the hall the person is standing in, pinned on top.
class HereCard extends StatelessWidget {
  const HereCard({
    super.key,
    required this.place,
    required this.hall,
    required this.now,
  });

  final CampusPlace place;
  final HallSummary hall;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final meal = hall.mealAt(now);
    // The meal on now or coming up; the hall's name once it's done for the day.
    final upcoming = hall.state.status != HallStatus.closed ? meal : null;
    return Semantics(
      button: true,
      label: 'You’re at ${place.name}. ${hall.state.detail}. Open the menu.',
      excludeSemantics: true,
      child: Material(
        color: c.heroGround,
        borderRadius: Corners.mdAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: hall.menu == null || hall.menu!.closed
              ? null
              : () => context.go(Routes.hall(hall.slug)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ArgyleBand(height: 14),
              Padding(
                padding: const EdgeInsets.all(Space.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'YOU’RE AT ${place.name.toUpperCase()}',
                            style: CcType.label.copyWith(
                              color: Brand.carolinaOnDark,
                            ),
                          ),
                          const SizedBox(height: Space.xs),
                          Text(
                            upcoming != null
                                ? '${upcoming.name} menu'
                                : hall.name,
                            style: CcType.title.copyWith(color: c.heroInk),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              StatusDiamond(hall.state.status, size: 10),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  hall.state.detail,
                                  style: CcType.caption.copyWith(
                                    color: c.heroMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: c.heroInk),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Offline · showing menus saved on this phone." (or iPad)
class _OfflineNote extends StatelessWidget {
  const _OfflineNote();

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Padding(
      padding: const EdgeInsets.only(top: Space.lg),
      child: Row(
        key: const Key('offline-note'),
        children: [
          Diamond(color: c.closed, size: 9, outline: true),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              'Offline · showing menus saved on this ${deviceNoun(context)}. '
              'Hours may have changed.',
              style: CcType.caption.copyWith(color: c.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// A button label that stays on one line in a fixed-width card, shrinking a
/// little at the largest text sizes rather than wrapping out of the button.
class _OneLine extends StatelessWidget {
  const _OneLine(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(text, maxLines: 1, softWrap: false),
  );
}
