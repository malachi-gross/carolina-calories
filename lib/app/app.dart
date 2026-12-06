import 'package:flutter/material.dart';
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
      builder: (context, child) =>
          CapScale(max: CapScale.app, child: child ?? const SizedBox()),
    );
  }
}
