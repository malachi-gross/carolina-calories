import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/dining.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/food/meals.dart';
import '../log/log_actions.dart';
import 'dining_providers.dart';
import 'item_sheet.dart';
import 'menu_body.dart';

/// A chain's published menu (Subway, Bojangles, Chick-fil-A), with where the
/// numbers come from.
class ChainScreen extends ConsumerWidget {
  const ChainScreen({super.key, required this.slug});
  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cc;
    final now = ref.watch(nowProvider).valueOrNull ?? DateTime.now();
    final menus = ref.watch(staticMenusProvider);
    final menu = menus.valueOrNull
        ?.where((m) => m.location == slug)
        .firstOrNull;
    // A chain is a place like any other: show its hours as a hall does.
    final place = ref
        .watch(hallsProvider)
        .valueOrNull
        ?.where((h) => h.slug == slug)
        .firstOrNull;
    final building = menu == null || menu.venue.isEmpty
        ? null
        : buildingName(menu.venue);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CapScale(
              max: CapScale.headline,
              child: Text(
                menu?.locationName ?? '',
                style: CcType.headline.copyWith(fontSize: 26, color: c.ink),
              ),
            ),
            if (place != null)
              Row(
                key: const Key('chain-status'),
                children: [
                  StatusDiamond(place.state.status, size: 10),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      [place.detail, ?building].join(' · '),
                      overflow: TextOverflow.ellipsis,
                      style: CcType.caption.copyWith(color: c.inkMuted),
                    ),
                  ),
                ],
              )
            else if (building != null)
              Text(building, style: CcType.caption.copyWith(color: c.inkMuted)),
          ],
        ),
      ),
      body: menus.when(
        loading: () => const Center(child: DiamondLoader()),
        error: (e, _) => LoadError(
          what: 'this menu',
          error: e,
          onRetry: () => ref.invalidate(staticMenusProvider),
        ),
        data: (_) {
          if (menu == null) {
            return const EmptyState(
              title: 'Menu not found',
              body: 'This menu isn’t in the app right now.',
            );
          }
          return MenuBody(
            groupNoun: 'section',
            groups: [
              for (final s in menu.sections) (name: s.name, items: s.items),
            ],
            place: LogPlace(
              location: menu.location,
              locationName: menu.locationName,
              source: 'static',
            ),
            targets: LogTargets(
              logSlot: MealSlot.at(now),
              planSlot: nextSlotAfter(now),
            ),
            header: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.lg,
                    Space.sm,
                    Space.lg,
                    0,
                  ),
                  child: ChainSourceCard(menu: menu),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Where a chain's numbers come from.
enum NutritionTrust {
  /// Checked against the chain's published nutrition.
  official,

  /// The chain publishes none; these are reasoned estimates.
  estimate,

  /// Carried over and not yet checked.
  unverified;

  static NutritionTrust of(StaticMenu m) {
    if (m.source?.kind == 'estimate') return estimate;
    return isVerified(m) ? official : unverified;
  }

  /// "Official nutrition, Oct 2026", "Estimated nutrition".
  String label(StaticMenu m, {String sep = ' · as of '}) {
    final asOf = formatAsOf(m.source?.asOf);
    return switch (this) {
      official => 'Official nutrition${asOf == null ? '' : '$sep$asOf'}',
      estimate => 'Estimated nutrition',
      unverified => 'Unverified nutrition',
    };
  }
}

/// True when the chain's numbers were checked against its official data.
bool isVerified(StaticMenu m) =>
    m.source?.url != null && m.source?.asOf != null;

/// "Oct 2026" from "2026-10".
String? formatAsOf(String? asOf) {
  if (asOf == null) return null;
  final parts = asOf.split('-');
  final y = int.tryParse(parts.first);
  final mo = parts.length > 1 ? int.tryParse(parts[1]) : null;
  if (y == null) return asOf;
  if (mo == null) return '$y';
  return DateFormat('MMM y').format(DateTime(y, mo));
}

class ChainSourceCard extends StatelessWidget {
  const ChainSourceCard({super.key, required this.menu});
  final StaticMenu menu;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final trust = NutritionTrust.of(menu);
    final verified = trust == NutritionTrust.official;
    // Estimates are honest guesses, not a warning: shown in the accent.
    final tone = switch (trust) {
      NutritionTrust.official => c.open,
      NutritionTrust.estimate => c.accentText,
      NutritionTrust.unverified => c.warning,
    };
    return Container(
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        color: verified ? c.surface : tone.withValues(alpha: 0.07),
        borderRadius: Corners.mdAll,
        border: Border.all(
          color: verified ? c.line : tone.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Diamond(color: tone, size: 10),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(
                  trust.label(menu),
                  style: CcType.subtitle.copyWith(
                    fontSize: 15,
                    color: verified ? c.ink : tone,
                  ),
                ),
              ),
            ],
          ),
          if (menu.source?.name case final name?) ...[
            const SizedBox(height: Space.xs),
            Text(
              'Source: $name',
              style: CcType.caption.copyWith(color: c.inkMuted),
            ),
          ],
          if (menu.notes case final notes? when notes.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            Text(notes, style: CcType.caption.copyWith(color: c.inkMuted)),
          ],
        ],
      ),
    );
  }
}
