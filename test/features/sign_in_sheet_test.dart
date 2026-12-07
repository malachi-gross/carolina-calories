import 'dart:async';

import 'package:carolina_calories/data/auth_service.dart';
import 'package:carolina_calories/data/providers.dart';
import 'package:carolina_calories/design/theme.dart';
import 'package:carolina_calories/features/auth/save_data_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Email sign-in that finishes when the test says so.
class SlowAuth implements AuthService {
  final done = Completer<void>();

  @override
  Future<void> signInWithEmail(String email, String password) => done.future;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  late SlowAuth auth;

  Future<void> openAndSubmit(WidgetTester t) async {
    auth = SlowAuth();
    await t.pumpWidget(
      ProviderScope(
        overrides: [authServiceProvider.overrideWithValue(auth)],
        child: MaterialApp(
          theme: CcTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => showSaveDataSheet(context, signIn: true),
                  child: const Text('Home'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Home'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('continue-email')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('email')), 'a@example.test');
    await t.enterText(find.byKey(const Key('password')), 'pw');
    await t.tap(find.byKey(const Key('email-submit')));
    await t.pump();
  }

  testWidgets('a tap outside mid-sign-in keeps the sheet; it closes once, '
      'leaving the page under it', (t) async {
    await openAndSubmit(t);

    await t.tapAt(const Offset(10, 10)); // the barrier
    // (pumpAndSettle would wait on the busy spinner forever)
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Welcome back'), findsOneWidget);

    auth.done.complete();
    await t.pumpAndSettle();
    expect(find.text('Welcome back'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Signed in.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'if the sheet is gone when sign-in ends, nothing else is popped',
    (t) async {
      await openAndSubmit(t);

      // Gone some other way (the router replacing the stack, a drag).
      Navigator.of(t.element(find.text('Welcome back'))).pop();
      await t.pump(const Duration(milliseconds: 500));

      auth.done.complete();
      await t.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
