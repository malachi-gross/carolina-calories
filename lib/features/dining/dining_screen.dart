import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/router.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/dining/hours.dart';
import '../../domain/picks/smart_picks.dart';
import '../../domain/time/day_key.dart';
import 'dining_providers.dart';

class DiningScreen extends ConsumerWidget {
  const DiningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cc;
    final now = ref.watch(nowProvider).valueOrNull ?? DateTime.now();
    final halls = ref.watch(hallsProvider);
    final picks = ref.watch(picksProvider);
    final hideCalories = ref.watch(prefsProvider).hideCalories;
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
                      Text(
                        headline,
                        style: CcType.headline.copyWith(
                          fontSize: 34,
                          color: c.ink,
                        ),
                      ),
                    ],
                  ),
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
                    height: 196,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.gutter,
                      ),
                      children: [
                        for (final p in picks.plates)
                          _PickCard.plate(p, list, hideCalories: hideCalories),
                        for (final s in picks.items.take(5))
                          _PickCard.item(s, hideCalories: hideCalories),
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

class _PickCard extends StatelessWidget {
  const _PickCard({
    required this.overline,
    required this.title,
    required this.subtitle,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.hideCalories,
  });

  factory _PickCard.plate(
    Plate p,
    List<HallSummary> halls, {
    required bool hideCalories,
  }) {
    final hall = halls.where((h) => h.slug == p.location).firstOrNull;
    return _PickCard(
      overline: 'Plate · ${hall?.name ?? p.location}',
      title: p.items.map((i) => i.name).join(', '),
      subtitle: '${p.items.length} items · ${p.items.first.station}',
      calories: p.calories,
      proteinG: p.proteinG,
      carbsG: p.carbsG,
      fatG: p.fatG,
      hideCalories: hideCalories,
    );
  }

  factory _PickCard.item(ScoredPick s, {required bool hideCalories}) =>
      _PickCard(
        overline: s.item.locationName ?? s.item.location,
        title: s.item.name,
        subtitle: s.item.station,
        calories: s.item.energy,
        proteinG: s.item.proteinG,
        carbsG: s.item.carbsG,
        fatG: s.item.fatG,
        hideCalories: hideCalories,
      );

  final String overline, title, subtitle;
  final double? calories, proteinG, carbsG, fatG;

  /// A typical meal (a third of a 2,000-kcal day) for the mini meter.
  static const _ref = (kcal: 650.0, p: 40.0, c: 75.0, f: 22.0);
  final bool hideCalories;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Container(
      width: 262,
      margin: const EdgeInsets.only(right: Space.md),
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
                        : calories! / _ref.kcal,
                    color: c.kcal,
                  ),
                  MeterSegment(
                    fraction: proteinG == null ? null : proteinG! / _ref.p,
                    color: c.protein,
                  ),
                  MeterSegment(
                    fraction: carbsG == null ? null : carbsG! / _ref.c,
                    color: c.carbs,
                  ),
                  MeterSegment(
                    fraction: fatG == null ? null : fatG! / _ref.f,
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
        ],
      ),
    );
  }
}
