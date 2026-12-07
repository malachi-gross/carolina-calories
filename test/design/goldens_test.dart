import 'package:carolina_calories/design/components.dart';
import 'package:carolina_calories/design/theme.dart';
import 'package:carolina_calories/domain/food/dietary.dart';
import 'package:carolina_calories/features/gallery/gallery_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget frame(ThemeData theme, Widget child) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: theme,
  home: Scaffold(body: child),
);

Future<void> pumpAt(WidgetTester t, Size size, Widget w) async {
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(w);
  // The meter animates in; the loader never settles, so pump a fixed time.
  await t.pump(const Duration(seconds: 2));
}

void main() {
  for (final (name, theme) in [
    ('light', CcTheme.light()),
    ('dark', CcTheme.dark()),
  ]) {
    group(name, () {
      testWidgets('diamond meter', (t) async {
        await pumpAt(
          t,
          const Size(320, 320),
          frame(
            theme,
            Builder(
              builder: (context) => Center(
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
            ),
          ),
        );
        await expectLater(
          find.byType(DiamondMeter),
          matchesGoldenFile('goldens/meter_$name.png'),
        );
      });

      testWidgets('menu card', (t) async {
        await pumpAt(
          t,
          const Size(390, 420),
          frame(
            theme,
            const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  SectionLabel(
                    'The Kitchen Table',
                    bullet: true,
                    trailing: '4 items',
                  ),
                  CcCard(
                    children: [
                      ItemRow(
                        name: 'Asian Five-Spice Chicken Breast',
                        calories: 240,
                        proteinG: 36,
                        tags: ['halal', 'made-without-gluten'],
                        favorite: true,
                      ),
                      ItemRow(
                        name: 'Basmati Rice',
                        calories: 210,
                        proteinG: 4,
                        tags: ['vegan', 'halal'],
                        selected: true,
                      ),
                      ItemRow(
                        name: 'Sesame Roasted Carrots',
                        calories: 90,
                        proteinG: 1,
                        allergenHits: [Allergen.sesame],
                      ),
                      ItemRow(name: 'Chef’s Special Soup'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        await expectLater(
          find.byType(Column).first,
          matchesGoldenFile('goldens/menu_card_$name.png'),
        );
      });

      testWidgets('gallery', (t) async {
        await pumpAt(
          t,
          const Size(390, 3600),
          frame(theme, const GalleryBody()),
        );
        await expectLater(
          find.byType(GalleryBody),
          matchesGoldenFile('goldens/gallery_$name.png'),
        );
      });
    });
  }

  testWidgets('unknown values never render as zero', (t) async {
    await t.pumpWidget(
      frame(
        CcTheme.light(),
        const Column(
          children: [
            ItemRow(name: 'Soup'),
            MacroChips(),
          ],
        ),
      ),
    );
    expect(find.text('0'), findsNothing);
    expect(find.text('—'), findsWidgets);
  });

  testWidgets('allergen hits are announced', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(
      frame(
        CcTheme.light(),
        const ItemRow(
          name: 'Carrots',
          calories: 90,
          proteinG: 1,
          allergenHits: [Allergen.sesame],
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('contains Sesame')), findsOneWidget);
    handle.dispose();
  });
}
