import 'package:flutter/material.dart';

import '../../design/components.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Scaffold(
      appBar: AppBar(title: const Text('Today')),
      body: ListView(
        padding: const EdgeInsets.all(Space.gutter),
        children: [
          Center(
            child: DiamondMeter.macros(
              context,
              kcal: 0,
              kcalTarget: 2000,
              protein: 0,
              proteinTarget: 120,
              carbs: 0,
              carbsTarget: 230,
              fat: 0,
              fatTarget: 65,
            ),
          ),
          const EmptyState(
            title: 'Nothing logged yet',
            body:
                'Logging arrives with the Today step. Menus are live on Dining.',
          ),
          Text(
            'Targets shown are placeholders until goals are set up.',
            textAlign: TextAlign.center,
            style: CcType.caption.copyWith(color: c.inkFaint),
          ),
        ],
      ),
    );
  }
}
