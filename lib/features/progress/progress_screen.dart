import 'package:flutter/material.dart';

import '../../design/components.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: const Center(
        child: EmptyState(
          title: 'Trends live here',
          body:
              'Weight trend, weekly check-ins and averages over the days you logged.',
        ),
      ),
    );
  }
}
