import 'dart:ui' show Tristate;

import 'package:carolina_calories/design/components.dart';
import 'package:carolina_calories/design/components/cap_scale.dart';
import 'package:carolina_calories/design/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/dynamic_type_test.dart' show largest;

const chase = [
  'Continental',
  'Brunch',
  'Late Lunch',
  'Dinner',
  'Late Dinner',
  'Late Night',
];

Future<List<int>> pump(
  WidgetTester t,
  List<String> meals, {
  double text = 1,
  bool dark = false,
  int selected = 0,
}) async {
  t.view.physicalSize = const Size(440, 956) * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final taps = <int>[];
  await t.pumpWidget(
    MaterialApp(
      theme: dark ? CcTheme.dark() : CcTheme.light(),
      home: Scaffold(
        body: CapScale(
          max: CapScale.app,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) => MealTabs(
                meals: meals,
                selected: selected,
                onSelected: (i) {
                  taps.add(i);
                  setState(() => selected = i);
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return taps;
}

/// Whether every visible name is shown whole, not cut to "Lat…".
void expectWhole(WidgetTester t, String name) {
  final text = find.text(name);
  expect(text, findsOneWidget);
  final p = t.renderObject<RenderParagraph>(text);
  expect(p.didExceedMaxLines, isFalse, reason: '$name is truncated');
}

void main() {
  testWidgets('three meals share the width and do not scroll', (t) async {
    await pump(t, const ['Breakfast', 'Lunch', 'Dinner']);
    expect(find.byType(SingleChildScrollView), findsNothing);
    for (final m in ['Breakfast', 'Lunch', 'Dinner']) {
      expectWhole(t, m);
    }
  });

  testWidgets('six meals scroll rather than cut names short', (t) async {
    final taps = await pump(t, chase);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expectWhole(t, 'Late Lunch');
    await t.tap(find.text('Late Lunch'));
    await t.pumpAndSettle();
    expect(taps, [2]);
  });

  for (final dark in [false, true]) {
    testWidgets(
      'largest text (${dark ? 'dark' : 'light'}): the selected meal is '
      'whole and in view',
      (t) async {
        await pump(t, chase, text: largest, dark: dark, selected: 4);
        expect(t.takeException(), isNull);
        expectWhole(t, 'Late Dinner');
        final box = t.getRect(find.text('Late Dinner'));
        expect(box.left, greaterThanOrEqualTo(0));
        expect(box.right, lessThanOrEqualTo(440));
      },
    );
  }

  testWidgets('the selected meal reads as selected', (t) async {
    final handle = t.ensureSemantics();
    await pump(t, chase, selected: 1);
    SemanticsNode node(String m) => t.getSemantics(find.text(m));
    expect(node('Brunch').flagsCollection.isSelected, Tristate.isTrue);
    expect(node('Dinner').flagsCollection.isSelected, Tristate.isFalse);
    handle.dispose();
  });

  testWidgets('centring the selected meal never scrolls the page', (t) async {
    t.view.physicalSize = const Size(440, 956) * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final page = ScrollController();
    addTearDown(page.dispose);
    await t.pumpWidget(
      MaterialApp(
        theme: CcTheme.light(),
        home: Scaffold(
          body: ListView(
            controller: page,
            children: [
              const SizedBox(height: 700),
              MealTabs(meals: chase, selected: 5, onSelected: (_) {}),
              const SizedBox(height: 700),
            ],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(page.offset, 0);
    final row = t.widget<SingleChildScrollView>(
      find.byType(SingleChildScrollView),
    );
    expect(row.controller!.offset, greaterThan(0));
  });
}
