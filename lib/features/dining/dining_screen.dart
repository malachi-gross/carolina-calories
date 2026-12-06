import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/router.dart';
import '../../data/models/dining.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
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

class DiningScreen extends ConsumerWidget {
  const DiningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cc;
    final now = ref.watch(nowProvider).valueOrNull ?? DateTime.now();
    final halls = ref.watch(hallsProvider);
    final picks = ref.watch(picksProvider);
    final prefs = ref.watch(prefsProvider);
    final hideCalories = prefs.hideCalories;
    final here = ref.watch(herePlaceProvider).valueOrNull;
    final chains = ref.watch(staticMenusProvider).valueOrNull ?? const [];
    final local = CampusTime.local(now);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: halls.when(
          loading: () => const Center(child: DiamondLoader()),
          error: (e, _) => EmptyState(
            title: 'Menus didn’t load',
            body: 'Check your connection and try again.\n$e',
          ),
          data: (list) {
            final open = list.where((h) => h.state.status.index <= 1).toList();
            final later = list
                .where((h) => h.state.status == HallStatus.later)
                .toList();
            final closed = list
                .where((h) => h.state.status == HallStatus.closed)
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
                if (here != null)
                  if (list.where((h) => h.slug == here.slug).firstOrNull
                      case final hall?)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Space.gutter,
                        Space.lg,
                        Space.gutter,
                        0,
                      ),
                      child: HereCard(place: here, hall: hall, now: now),
                    ),
                if (picks.plates.isNotEmpty || picks.items.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.gutter,
                      Space.xl,
                      Space.gutter,
                      Space.md,
                    ),
                    child: Text(
                      'Picks for you',
                      style: CcType.title.copyWith(color: c.ink),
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
                            now: now,
                            hideCalories: hideCalories,
                          ),
                        for (final s in picks.items.take(5))
                          _PickCard.item(
                            s,
                            list,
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
                      if (list.isEmpty)
                        const EmptyState(
                          title: 'No menus yet today',
                          body: 'Menus sync each morning. Check back soon.',
                        ),
                      for (final (label, group) in [
                        ('Open now', open),
                        ('Later today', later),
                        ('Closed', closed),
                      ])
                        if (group.isNotEmpty) ...[
                          SectionLabel(label),
                          CcCard(
                            children: [
                              for (final h in group)
                                HallRow(
                                  name: h.name,
                                  status: h.state.status,
                                  detail: [
                                    h.state.detail,
                                    if (h.state.status.index <= 1 &&
                                        h.stationCount != null)
                                      '${h.stationCount} stations',
                                  ].join(' · '),
                                  onTap: h.menu == null || h.menu!.closed
                                      ? null
                                      : () => context.go(Routes.hall(h.slug)),
                                ),
                            ],
                          ),
                        ],
                      if (chains.isNotEmpty) ...[
                        const SectionLabel('Chains'),
                        CcCard(
                          children: [
                            for (final m in chains)
                              _ChainRow(
                                menu: m,
                                onTap: () =>
                                    context.go(Routes.chain(m.location)),
                              ),
                          ],
                        ),
                      ],
                      if (!prefs.locationHints) const _LocationOptIn(),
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
    required this.now,
    required this.hideCalories,
    required this.isPlate,
  });

  factory _PickCard.plate(
    Plate p,
    List<HallSummary> halls, {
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
      now: now,
      hideCalories: hideCalories,
      isPlate: true,
    );
  }

  factory _PickCard.item(
    ScoredPick s,
    List<HallSummary> halls, {
    required DateTime now,
    required bool hideCalories,
  }) => _PickCard(
    overline: s.item.locationName ?? s.item.location,
    title: s.item.name,
    subtitle: s.item.station,
    items: [s.item],
    hall: halls.where((h) => h.slug == s.item.location).firstOrNull,
    now: now,
    hideCalories: hideCalories,
    isPlate: false,
  );

  final String overline, title, subtitle;
  final List<PickCandidate> items;
  final HallSummary? hall;
  final DateTime now;
  final bool isPlate;

  /// A typical meal (a third of a 2,000-kcal day) for the mini meter.
  static const _ref = (kcal: 650.0, p: 40.0, c: 75.0, f: 22.0);
  final bool hideCalories;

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
                segments: [
                  MeterSegment(
                    fraction: hideCalories || calories == null
                        ? null
                        : calories / _ref.kcal,
                    color: c.kcal,
                  ),
                  MeterSegment(
                    fraction: proteinG == null ? null : proteinG / _ref.p,
                    color: c.protein,
                  ),
                  MeterSegment(
                    fraction: carbsG == null ? null : carbsG / _ref.c,
                    color: c.carbs,
                  ),
                  MeterSegment(
                    fraction: fatG == null ? null : fatG / _ref.f,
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
                    child: const Text('Plan'),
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
                  child: Text(isPlate ? 'Log plate' : 'Log'),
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
    final open = hall.state.status.index <= 1;
    return Semantics(
      button: true,
      label: 'You’re at ${place.name}. ${hall.state.detail}. Open the menu.',
      excludeSemantics: true,
      child: Material(
        color: c.heroGround,
        borderRadius: Corners.mdAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go(Routes.hall(hall.slug)),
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
                            open && meal != null
                                ? '${meal.name} menu'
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

class _ChainRow extends StatelessWidget {
  const _ChainRow({required this.menu, required this.onTap});
  final StaticMenu menu;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final verified = isVerified(menu);
    final asOf = formatAsOf(menu.source?.asOf);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: Space.md,
        ),
        child: Row(
          children: [
            Diamond(color: verified ? c.accent : c.warning, size: 12),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    menu.locationName,
                    style: CcType.subtitle.copyWith(color: c.ink),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (menu.venue.isNotEmpty) menu.venue,
                      if (verified)
                        'Official nutrition${asOf == null ? '' : ', $asOf'}'
                      else
                        'Unverified nutrition',
                    ].join(' · '),
                    style: CcType.caption.copyWith(
                      color: verified ? c.inkMuted : c.warning,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: c.inkMuted),
          ],
        ),
      ),
    );
  }
}

/// A quiet offer to pin the hall you're standing in. Location is only used
/// while the app is open, and only to recognise a dining building.
class _LocationOptIn extends ConsumerStatefulWidget {
  const _LocationOptIn();

  @override
  ConsumerState<_LocationOptIn> createState() => _LocationOptInState();
}

class _LocationOptInState extends ConsumerState<_LocationOptIn> {
  bool _busy = false;

  Future<void> _enable() async {
    setState(() => _busy = true);
    final ok = await ref.read(locationServiceProvider).request();
    if (ok) {
      // Applied locally at once; never wait on the server for a toggle.
      unawaited(
        ref.read(profileRepositoryProvider).patch({
          'prefs.location_hints': true,
        }),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location is off. You can allow it in Settings.'),
        ),
      );
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Padding(
      padding: const EdgeInsets.only(top: Space.xl),
      child: CcCard(
        dashed: true,
        onTap: _busy ? null : _enable,
        children: [
          Padding(
            padding: const EdgeInsets.all(Space.lg),
            child: Row(
              children: [
                Icon(Icons.near_me_outlined, color: c.accentText),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pin the hall you’re in',
                        style: CcType.subtitle.copyWith(
                          fontSize: 15,
                          color: c.ink,
                        ),
                      ),
                      Text(
                        'Uses your location only while the app is open.',
                        style: CcType.caption.copyWith(color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
