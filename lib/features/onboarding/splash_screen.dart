import 'package:flutter/material.dart';

import '../../design/components.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandMark(size: 72),
            SizedBox(height: 32),
            DiamondLoader(),
          ],
        ),
      ),
    );
  }
}
