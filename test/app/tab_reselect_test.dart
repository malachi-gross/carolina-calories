import 'package:carolina_calories/app/shell.dart';
import 'package:carolina_calories/design/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Widget list(String name) => Scaffold(
  body: ListView(
    children: [
      for (var i = 0; i < 80; i++)
        SizedBox(height: 60, child: Text('$name $i')),
    ],
  ),
);

GoRouter router() => GoRouter(
  initialLocation: '/dining',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => AppShell(shell: shell),
      branches: [
        for (final (i, name) in ['dining', 'today', 'progress', 'me'].indexed)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/$name',
                builder: (_, _) => TabRoot(i, child: list(name)),
                routes: [
                  GoRoute(
                    path: 'hall',
                    builder: (_, _) =>
                        const Scaffold(body: Center(child: Text('Chase'))),
                  ),
                ],
              ),
            ],
          ),
      ],
    ),
  ],
);

double offset(WidgetTester t) =>
    t.state<ScrollableState>(find.byType(Scrollable).first).position.pixels;

Finder tab(String label) => find.bySemanticsLabel(label);

void main() {
  late GoRouter r;

  Future<void> pump(WidgetTester t, {bool reduceMotion = false}) async {
    r = router();
    addTearDown(r.dispose);
    await t.pumpWidget(
      MaterialApp.router(
        theme: CcTheme.light(),
        routerConfig: r,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('tapping the tab you are on scrolls it to the top', (t) async {
    await pump(t);
    await t.drag(find.byType(ListView), const Offset(0, -1500));
    await t.pumpAndSettle();
    expect(offset(t), greaterThan(0));

    await t.tap(tab('Dining'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(offset(t), greaterThan(0), reason: 'it animates up');
    await t.pumpAndSettle();
    expect(offset(t), 0);
  });

  testWidgets(
    'on a pushed screen, the first tap goes back, keeping the scroll',
    (t) async {
      await pump(t);
      await t.drag(find.byType(ListView), const Offset(0, -1500));
      await t.pumpAndSettle();
      final scrolled = offset(t);
      r.go('/dining/hall');
      await t.pumpAndSettle();
      expect(find.text('Chase'), findsOneWidget);

      await t.tap(tab('Dining'));
      await t.pumpAndSettle();
      expect(find.text('Chase'), findsNothing);
      expect(offset(t), scrolled);

      await t.tap(tab('Dining'));
      await t.pumpAndSettle();
      expect(offset(t), 0);
    },
  );

  testWidgets('switching tabs leaves the other tab where it was', (t) async {
    await pump(t);
    await t.drag(find.byType(ListView), const Offset(0, -1500));
    await t.pumpAndSettle();
    final scrolled = offset(t);

    await t.tap(tab('Today'));
    await t.pumpAndSettle();
    expect(find.text('today 0'), findsOneWidget);
    await t.tap(tab('Today')); // Today is already at the top: no change
    await t.pumpAndSettle();

    await t.tap(tab('Dining'));
    await t.pumpAndSettle();
    expect(offset(t), scrolled);
  });

  testWidgets('with Reduce Motion it jumps', (t) async {
    await pump(t, reduceMotion: true);
    await t.drag(find.byType(ListView), const Offset(0, -1500));
    await t.pumpAndSettle();
    await t.tap(tab('Dining'));
    await t.pump();
    expect(offset(t), 0);
  });
}
