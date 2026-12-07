import 'package:carolina_calories/design/theme.dart';
import 'package:carolina_calories/features/auth/save_data_sheet.dart';
import 'package:carolina_calories/features/onboarding/welcome_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('welcome screen', (t) async {
    t.view.physicalSize = const Size(430, 932) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: CcTheme.light(),
          home: const WelcomeScreen(),
        ),
      ),
    );
    await t.pump(const Duration(seconds: 1));
    await expectLater(
      find.byType(WelcomeScreen),
      matchesGoldenFile('goldens/welcome.png'),
    );
  });

  for (final (name, theme) in [
    ('light', CcTheme.light()),
    ('dark', CcTheme.dark()),
  ]) {
    testWidgets('Google button follows Google’s branding ($name)', (t) async {
      t.view.physicalSize = const Size(360, 80) * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      var taps = 0;
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(12),
              child: GoogleButton(onPressed: () => taps++),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Continue with Google'), findsOneWidget);
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/google_button_$name.png'),
      );
      await t.tap(find.byType(GoogleButton));
      expect(taps, 1);
    });
  }
}
