import 'package:carolina_calories/app/app.dart';
import 'package:carolina_calories/app/router.dart';
import 'package:carolina_calories/design/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Light icons (for a dark background) or dark icons.
bool lightIcons() =>
    SystemChrome.latestStyle?.statusBarIconBrightness == Brightness.light;

const navy = AnnotatedRegion<SystemUiOverlayStyle>(
  value: SystemUiOverlayStyle.light,
  child: ColoredBox(color: Color(0xFF0E2042), child: SizedBox.expand()),
);

Widget app(GoRouter r, {ThemeMode mode = ThemeMode.light}) =>
    MaterialApp.router(
      theme: CcTheme.light(),
      darkTheme: CcTheme.dark(),
      themeMode: mode,
      routerConfig: r,
      builder: appBuilder,
    );

GoRouter router({required bool fade}) => GoRouter(
  initialLocation: '/plain',
  routes: [
    GoRoute(
      path: '/plain',
      builder: (_, _) => const Scaffold(body: Text('plain')),
    ),
    GoRoute(
      path: '/welcome',
      pageBuilder: fade
          ? (_, s) => fadePage(s, navy)
          : (_, s) => MaterialPage(key: s.pageKey, child: navy),
    ),
  ],
);

void main() {
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('a screen without its own style follows the theme '
        '(${mode.name})', (t) async {
      final r = router(fade: true);
      addTearDown(r.dispose);
      await t.pumpWidget(app(r, mode: mode));
      await t.pumpAndSettle();
      expect(lightIcons(), mode == ThemeMode.dark);
    }, variant: ios);
  }

  testWidgets('leaving the navy Welcome restores dark icons in light mode', (
    t,
  ) async {
    final r = router(fade: true)..go('/welcome');
    addTearDown(r.dispose);
    await t.pumpWidget(app(r));
    await t.pumpAndSettle();
    expect(lightIcons(), isTrue);
    r.go('/plain');
    await t.pumpAndSettle();
    expect(lightIcons(), isFalse);
  }, variant: ios);

  for (final fade in [true, false]) {
    testWidgets('Welcome ${fade ? 'fades' : 'slides'} in: icons are '
        '${fade ? 'light from the first frame' : 'dark on navy mid-slide'}', (
      t,
    ) async {
      final r = router(fade: fade);
      addTearDown(r.dispose);
      await t.pumpWidget(app(r));
      await t.pumpAndSettle();
      expect(lightIcons(), isFalse);
      r.go('/welcome');
      await t.pump();
      await t.pump(const Duration(milliseconds: 32));
      // The slide is the bug this guards against; the fade is the fix.
      expect(lightIcons(), fade);
      await t.pumpAndSettle();
      expect(lightIcons(), isTrue);
    }, variant: ios);
  }
}
