import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/dining/hours.dart';
import '../tokens.dart';
import '../type.dart';
import 'diamond.dart';

/// Four diamonds pulsing in turn. Replaces spinners everywhere.
class DiamondLoader extends StatefulWidget {
  const DiamondLoader({super.key, this.size = 28});
  final double size;

  @override
  State<DiamondLoader> createState() => _DiamondLoaderState();
}

class _DiamondLoaderState extends State<DiamondLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final s = widget.size;
    final d = s / 2 - 1;
    const order = [0, 2, 3, 1]; // top, right, bottom, left
    final pos = [
      Offset(s / 4, 0),
      Offset(0, s / 4),
      Offset(s / 2, s / 4),
      Offset(s / 4, s / 2),
    ];
    return Semantics(
      label: 'Loading',
      child: SizedBox.square(
        dimension: s,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Stack(
            children: [
              for (var i = 0; i < 4; i++)
                Positioned(
                  left: pos[i].dx,
                  top: pos[i].dy,
                  child: Opacity(
                    opacity: _pulse(_c.value, order.indexOf(i)),
                    child: Diamond(
                      color: i == 0 || i == 3 ? cc.accent : cc.ink,
                      size: d,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static double _pulse(double t, int slot) {
    final phase = (t * 4 - slot) % 4;
    return phase < 1 ? 1 - phase * 0.75 : 0.25;
  }
}

/// Segmented meal switcher: "Breakfast | Lunch | Dinner".
class MealTabs extends StatelessWidget {
  const MealTabs({
    super.key,
    required this.meals,
    required this.selected,
    required this.onSelected,
  });

  final List<String> meals;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.raised, borderRadius: Corners.mdAll),
      child: Row(
        children: [
          for (var i = 0; i < meals.length; i++)
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onSelected(i);
                  },
                  child: AnimatedContainer(
                    duration: Motion.of(context, Motion.fast),
                    curve: Motion.standard,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == selected
                          ? (dark ? c.accent : c.ink)
                          : Colors.transparent,
                      borderRadius: Corners.smAll,
                    ),
                    child: Text(
                      meals[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CcType.caption.copyWith(
                        fontWeight: i == selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: i == selected
                            ? (dark ? Brand.nightGround : Colors.white)
                            : c.inkMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A filter pill: outlined, ink-filled when on.
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final on = dark ? c.accent : c.ink;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? on : c.surface,
        shape: StadiumBorder(side: BorderSide(color: selected ? on : c.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: CcType.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? (dark ? Brand.nightGround : Colors.white)
                      : c.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A hall in the Dining list: status diamond, name, "Dinner until 8:00".
class HallRow extends StatelessWidget {
  const HallRow({
    super.key,
    required this.name,
    required this.status,
    required this.detail,
    this.badge,
    this.onTap,
  });

  final String name;
  final HallStatus status;
  final String detail;
  final String? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.lg,
            vertical: Space.md,
          ),
          child: Row(
            children: [
              StatusDiamond(status, size: 14),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: CcType.subtitle.copyWith(color: c.ink)),
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: CcType.caption.copyWith(color: c.inkMuted),
                    ),
                  ],
                ),
              ),
              if (badge != null)
                Text(
                  badge!,
                  style: CcType.caption.copyWith(
                    color: c.accentText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
