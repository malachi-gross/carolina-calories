import 'package:carolina_calories/design/components.dart';
import 'package:carolina_calories/design/theme.dart';
import 'package:carolina_calories/design/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
import 'log_flow_test.dart' show pumpHall, seed;

/// Records HapticFeedback calls.
List<String> recordHaptics(WidgetTester t) {
  final calls = <String>[];
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        calls.add(call.arguments as String);
      }
      return null;
    },
  );
  addTearDown(
    () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return calls;
}

Widget host(Widget child, {bool reduceMotion = false}) => MaterialApp(
  theme: CcTheme.light(),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('Reduce Motion makes movement instant', (t) async {
    late Duration normal, reduced;
    await t.pumpWidget(
      host(
        Builder(
          builder: (c) {
            normal = Motion.of(c, Motion.slow);
            return const SizedBox();
          },
        ),
      ),
    );
    await t.pumpWidget(
      host(
        Builder(
          builder: (c) {
            reduced = Motion.of(c, Motion.slow);
            return const SizedBox();
          },
        ),
        reduceMotion: true,
      ),
    );
    expect(normal, Motion.slow);
    expect(reduced, Duration.zero);
  });

  testWidgets('a swipe arms with one tick past the threshold', (t) async {
    final haptics = recordHaptics(t);
    var dismissed = 0;
    await t.pumpWidget(
      host(
        Column(
          children: [
            SwipeAction(
              dismissKey: const ValueKey('row'),
              label: 'Delete',
              color: Colors.red,
              onColor: Colors.white,
              direction: DismissDirection.endToStart,
              threshold: 0.4,
              onDismissed: () => dismissed++,
              child: const SizedBox(
                height: 60,
                width: double.infinity,
                child: Text('Row'),
              ),
            ),
          ],
        ),
      ),
    );
    final g = await t.startGesture(t.getCenter(find.text('Row')));
    await g.moveBy(const Offset(-60, 0)); // not far enough
    await t.pump();
    expect(haptics, isEmpty);
    expect(t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 0.92);
    await g.moveBy(const Offset(-300, 0));
    await t.pump();
    expect(haptics, ['HapticFeedbackType.selectionClick']);
    expect(t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1.12);
    await g.up();
    await t.pumpAndSettle();
    expect(dismissed, 1);
  });

  testWidgets('a swipe-to-log lands even if the tab is switched mid-slide', (
    t,
  ) async {
    var logged = 0;
    final ticking = ValueNotifier(true);
    addTearDown(ticking.dispose);
    await t.pumpWidget(
      host(
        ValueListenableBuilder<bool>(
          valueListenable: ticking,
          // An offstage tab mutes its tickers, as the tab shell does.
          builder: (_, on, child) => TickerMode(enabled: on, child: child!),
          child: Column(
            children: [
              SwipeAction(
                dismissKey: const ValueKey('row'),
                label: 'Log 1 serving',
                color: Colors.blue,
                onColor: Colors.white,
                confirmDismiss: (_) async {
                  logged++;
                  return false;
                },
                child: const SizedBox(
                  height: 60,
                  width: double.infinity,
                  child: Text('Row'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final g = await t.startGesture(t.getCenter(find.text('Row')));
    await g.moveBy(const Offset(300, 0));
    await t.pump();
    await g.up();
    ticking.value = false; // the person taps another tab right away
    await t.pump();
    expect(logged, 1);

    ticking.value = true; // and comes back: the slide finishes, no repeat
    await t.pumpAndSettle();
    expect(logged, 1);
    expect(find.text('Row'), findsOneWidget);

    // A second swipe is a second log.
    final g2 = await t.startGesture(t.getCenter(find.text('Row')));
    await g2.moveBy(const Offset(300, 0));
    await t.pump();
    await g2.up();
    await t.pumpAndSettle();
    expect(logged, 2);
  });

  testWidgets('tapping a row grows a card into the sheet, then clears', (
    t,
  ) async {
    final db = await seed();
    await pumpHall(t, db);
    final before = find.byType(Overlay).evaluate().length;
    await t.tap(find.text('Five-Spice Chicken'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    // Mid-flight: a growing card above the sheet.
    expect(find.byType(IgnorePointer), findsWidgets);
    await t.pumpAndSettle();
    expect(find.byType(Overlay).evaluate().length, before);
    expect(find.text('Log now'), findsOneWidget);
  });

  testWidgets('logging with a goal fills a mini meter in the snackbar', (
    t,
  ) async {
    final db = await seed();
    await db.collection('users').doc(uid).set({
      'onboarded': true,
      'goals': {
        'calories': 2000,
        'protein_g': 150,
        'carbs_g': 200,
        'fat_g': 70,
      },
    });
    await pumpHall(t, db);
    await t.drag(find.text('Five-Spice Chicken'), const Offset(300, 0));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    await t.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('log-meter')), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    final meter = t.widget<DiamondMeter>(find.byKey(const Key('log-meter')));
    // Filled to the new total, not left at the "before" state.
    expect(meter.segments.first.fraction, greaterThan(0));
  });
}
