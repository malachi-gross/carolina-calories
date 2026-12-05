import 'package:flutter/material.dart';

import '../../design/components.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/food/dietary.dart';

/// Every design component in one scroll, with a light/dark toggle. Used for
/// review in the simulator and as the subject of the golden tests.
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  Brightness? _forced;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    return Theme(
      data: _forced == null ? base : _themeFor(context, _forced!),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Components'),
            actions: [
              IconButton(
                tooltip: 'Switch light and dark',
                icon: Icon(
                  Theme.of(context).brightness == Brightness.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
                onPressed: () => setState(() {
                  _forced = Theme.of(context).brightness == Brightness.dark
                      ? Brightness.light
                      : Brightness.dark;
                }),
              ),
            ],
          ),
          body: const GalleryBody(),
        ),
      ),
    );
  }

  ThemeData _themeFor(BuildContext context, Brightness b) {
    final app = context.findAncestorWidgetOfExactType<MaterialApp>();
    return (b == Brightness.dark ? app?.darkTheme : app?.theme) ??
        Theme.of(context);
  }
}

/// The gallery contents, separate so golden tests can pump it directly.
class GalleryBody extends StatefulWidget {
  const GalleryBody({super.key});

  @override
  State<GalleryBody> createState() => _GalleryBodyState();
}

class _GalleryBodyState extends State<GalleryBody> {
  int _meal = 3;
  final _filters = <String>{'Halal'};

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    Widget h(String t) => SectionLabel(
      t,
      padding: const EdgeInsets.fromLTRB(0, Space.xxl, 0, Space.md),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.gutter, 0, Space.gutter, 64),
      children: [
        h('Brand'),
        Row(
          children: [
            const BrandMark(size: 56),
            const SizedBox(width: Space.lg),
            Expanded(
              child: Text(
                'Carolina Calories',
                style: CcType.headline.copyWith(color: c.ink),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.lg),
        const ClipRRect(borderRadius: Corners.smAll, child: ArgyleBand()),

        h('Colour'),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            for (final (name, color) in [
              ('Ground', c.ground),
              ('Surface', c.surface),
              ('Raised', c.raised),
              ('Ink', c.ink),
              ('Accent', c.accent),
              ('Accent text', c.accentText),
              ('Protein', c.protein),
              ('Carbs', c.carbs),
              ('Fat', c.fat),
              ('Open', c.open),
              ('Closing', c.closingSoon),
              ('Warning', c.warning),
            ])
              _Swatch(name, color),
          ],
        ),

        h('Type'),
        Text('1,240', style: CcType.display.copyWith(color: c.ink)),
        Text(
          'Dinner at Chase until 8:00',
          style: CcType.headline.copyWith(color: c.ink),
        ),
        const SizedBox(height: Space.sm),
        Text('Picks for dinner', style: CcType.title.copyWith(color: c.ink)),
        Text(
          'Asian Five-Spice Chicken Breast',
          style: CcType.subtitle.copyWith(color: c.ink),
        ),
        Text(
          'Every dining hall menu, what’s open right now, and picks that fit how you want to eat.',
          style: CcType.body.copyWith(color: c.ink),
        ),
        Text(
          'Lunch at Chase until 2:30',
          style: CcType.callout.copyWith(color: c.ink),
        ),
        Text(
          'The Kitchen Table · 4 items',
          style: CcType.caption.copyWith(color: c.inkMuted),
        ),
        Text(
          'THE KITCHEN TABLE',
          style: CcType.label.copyWith(color: c.accentText),
        ),

        h('Diamond meter'),
        Center(
          child: DiamondMeter.macros(
            context,
            kcal: 1240,
            kcalTarget: 2150,
            protein: 82,
            proteinTarget: 140,
            carbs: 140,
            carbsTarget: 230,
            fat: 41,
            fatTarget: 70,
          ),
        ),
        const SizedBox(height: Space.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            DiamondMeter.macros(
              context,
              size: 120,
              showLabels: false,
              kcal: 2400,
              kcalTarget: 2150,
              protein: 150,
              proteinTarget: 140,
              carbs: 260,
              carbsTarget: 230,
              fat: 90,
              fatTarget: 70,
            ),
            DiamondMeter.macros(
              context,
              size: 120,
              showLabels: false,
              hideCalories: true,
              kcal: 900,
              protein: 60,
              proteinTarget: 140,
              carbs: null,
              carbsTarget: 230,
              fat: 20,
              fatTarget: 70,
            ),
            DiamondMeter.macros(
              context,
              size: 32,
              showLabels: false,
              kcal: 610,
              kcalTarget: 650,
              protein: 48,
              proteinTarget: 40,
              carbs: 62,
              carbsTarget: 75,
              fat: 18,
              fatTarget: 22,
            ),
          ],
        ),
        const SizedBox(height: Space.sm),
        Text(
          'Over target, calories hidden with carbs unknown, and the pick-card size.',
          style: CcType.caption.copyWith(color: c.inkMuted),
          textAlign: TextAlign.center,
        ),

        h('Status'),
        CcCard(
          children: [
            HallRow(
              name: 'Chase',
              status: HallStatus.open,
              detail: 'Dinner until 8:00 · 18 stations',
              badge: 'You’re here',
              onTap: () {},
            ),
            HallRow(
              name: 'Lenoir',
              status: HallStatus.closingSoon,
              detail: 'Dinner until 6:10 · closes in 28 min',
              onTap: () {},
            ),
            const HallRow(
              name: 'Rams Head Market',
              status: HallStatus.later,
              detail: 'Opens at 11:00 am',
            ),
            const HallRow(
              name: 'The Pit',
              status: HallStatus.closed,
              detail: 'Closed for the day',
            ),
          ],
        ),

        h('Controls'),
        MealTabs(
          meals: const ['Continental', 'Brunch', 'Late Lunch', 'Dinner'],
          selected: _meal,
          onSelected: (i) => setState(() => _meal = i),
        ),
        const SizedBox(height: Space.md),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            for (final f in [
              'My filters · no sesame',
              'Halal',
              'Vegetarian',
              'High protein',
            ])
              FilterPill(
                label: f,
                selected: _filters.contains(f),
                onTap: () => setState(
                  () => _filters.contains(f)
                      ? _filters.remove(f)
                      : _filters.add(f),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.lg),
        FilledButton(onPressed: () {}, child: const Text('Log plate')),
        const SizedBox(height: Space.sm),
        OutlinedButton(onPressed: () {}, child: const Text('Plan for dinner')),
        TextButton(onPressed: () {}, child: const Text('Use email instead')),

        h('Item rows'),
        const SectionLabel(
          'The Kitchen Table',
          bullet: true,
          trailing: '4 items',
          padding: EdgeInsets.only(bottom: Space.sm),
        ),
        CcCard(
          children: [
            ItemRow(
              name: 'Asian Five-Spice Chicken Breast',
              calories: 240,
              proteinG: 36,
              tags: const ['halal', 'made-without-gluten'],
              favorite: true,
              onTap: () {},
            ),
            ItemRow(
              name: 'Basmati Rice',
              calories: 210,
              proteinG: 4,
              tags: const ['vegan', 'halal'],
              selected: true,
              onTap: () {},
            ),
            ItemRow(
              name: 'Sauteed Bok Choy',
              calories: 45,
              proteinG: 2,
              tags: const ['vegan', 'halal'],
              onTap: () {},
            ),
            ItemRow(
              name: 'Sesame Roasted Carrots',
              calories: 90,
              proteinG: 1,
              tags: const ['vegan'],
              allergenHits: const [Allergen.sesame],
              onTap: () {},
            ),
            ItemRow(name: 'Chef’s Special Soup', onTap: () {}),
          ],
        ),

        h('Macro chips'),
        const MacroChips(calories: 610, proteinG: 48, carbsG: 62, fatG: 18),
        const SizedBox(height: Space.sm),
        const MacroChips(calories: 320, proteinG: null, carbsG: 41, fatG: null),

        h('Planned'),
        CcCard(
          dashed: true,
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chicken Curry Wok',
                        style: CcType.subtitle.copyWith(
                          fontSize: 15,
                          color: c.ink,
                        ),
                      ),
                      Text(
                        'Chase · planned for 6:30',
                        style: CcType.caption.copyWith(color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: Brand.nightGround,
                    minimumSize: const Size(0, 40),
                  ),
                  onPressed: () {},
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Ate it'),
                ),
              ],
            ),
          ],
        ),

        h('Loading and empty'),
        const Center(child: DiamondLoader()),
        const EmptyState(
          title: 'Nothing logged yet',
          body: 'Log from a hall menu, or tap the diamond to add anything.',
        ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.name, this.color);
  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return SizedBox(
      width: 76,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: color,
              borderRadius: Corners.smAll,
              border: Border.all(color: c.line),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            name,
            style: CcType.caption.copyWith(fontSize: 11, color: c.inkMuted),
          ),
        ],
      ),
    );
  }
}
