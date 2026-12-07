import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/components/cap_scale.dart';
import '../design/theme.dart';
import 'push_wiring.dart';
import 'router.dart';

class CarolinaCaloriesApp extends ConsumerWidget {
  const CarolinaCaloriesApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(pushWiringProvider);
    return MaterialApp.router(
      title: 'Carolina Calories',
      debugShowCheckedModeBanner: false,
      theme: CcTheme.light(),
      darkTheme: CcTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: ref.watch(routerProvider),
      builder: appBuilder,
    );
  }
}

/// Wraps every screen: caps text scale, and gives the status bar a style
/// that follows the theme. Without a base style the bar keeps whatever a
/// screen last set (Welcome's light icons on a light screen); a screen
/// with its own AnnotatedRegion or AppBar still wins over this.
Widget appBuilder(BuildContext context, Widget? child) {
  final light = Theme.of(context).brightness == Brightness.light;
  return AnnotatedRegion<SystemUiOverlayStyle>(
    value: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
    child: CapScale(max: CapScale.app, child: child ?? const SizedBox()),
  );
}
