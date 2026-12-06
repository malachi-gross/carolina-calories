import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../design/components.dart';
import '../design/components/cap_scale.dart';
import '../design/tokens.dart';
import '../design/type.dart';
import '../features/quick_add/quick_add_sheet.dart';

/// Tabs: Dining · Today · [+] · Progress · Me. The diamond "+" opens quick add.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: CapScale(
        max: CapScale.tabBar,
        child: _NavBar(
          index: shell.currentIndex,
          onTap: (i) {
            HapticFeedback.selectionClick();
            shell.goBranch(i, initialLocation: i == shell.currentIndex);
          },
          onAdd: () => showQuickAdd(context),
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({
    required this.index,
    required this.onTap,
    required this.onAdd,
  });
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onAdd;

  static const _tabs = [
    (Icons.restaurant_outlined, Icons.restaurant, 'Dining'),
    (Icons.wb_sunny_outlined, Icons.wb_sunny, 'Today'),
    (Icons.show_chart_outlined, Icons.show_chart, 'Progress'),
    (Icons.person_outline, Icons.person, 'Me'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    Widget tab(int i) {
      final (icon, active, label) = _tabs[i];
      final on = i == index;
      return Expanded(
        child: Semantics(
          selected: on,
          button: true,
          label: label,
          excludeSemantics: true,
          child: InkResponse(
            onTap: () => onTap(i),
            radius: 36,
            child: SizedBox(
              height: 60,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    on ? active : icon,
                    size: 24,
                    color: on ? c.ink : c.inkMuted,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    style: CcType.caption.copyWith(
                      fontSize: 11,
                      fontWeight: on ? FontWeight.w700 : FontWeight.w600,
                      color: on ? c.ink : c.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  AnimatedOpacity(
                    opacity: on ? 1 : 0,
                    duration: Motion.fast,
                    child: Diamond(color: c.accent, size: 6),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              tab(0),
              tab(1),
              SizedBox(width: 72, child: _AddButton(onTap: onAdd)),
              tab(2),
              tab(3),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: 'Add food',
      excludeSemantics: true,
      child: Center(
        child: Material(
          color: dark ? c.accent : Brand.navy,
          shape: const DiamondBorder(),
          elevation: 3,
          shadowColor: Brand.navy.withValues(alpha: 0.4),
          child: InkWell(
            customBorder: const DiamondBorder(),
            onTap: () {
              HapticFeedback.mediumImpact();
              onTap();
            },
            child: SizedBox.square(
              dimension: 54,
              child: Icon(
                Icons.add,
                size: 26,
                color: dark ? Brand.nightGround : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
