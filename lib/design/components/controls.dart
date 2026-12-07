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
///
/// Segments share the width while every name fits. When they don't (six
/// meals at Chase, or the largest text sizes) the row scrolls instead, so
/// "Late Lunch" and "Late Night" never both read "Lat…".
class MealTabs extends StatefulWidget {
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
  State<MealTabs> createState() => _MealTabsState();
}

class _MealTabsState extends State<MealTabs> {
  static const _pad = Space.md;
  final _selectedKey = GlobalKey();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _reveal(animate: false);
  }

  @override
  void didUpdateWidget(MealTabs old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) _reveal();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Centers the selected meal when the row scrolls. Only this row moves:
  /// Scrollable.ensureVisible would also scroll the page around it.
  void _reveal({
    bool animate = true,
  }) => WidgetsBinding.instance.addPostFrameCallback((_) {
    final box = _selectedKey.currentContext?.findRenderObject();
    if (!mounted || !_scroll.hasClients || box is! RenderBox) return;
    final content = _scroll.position.context.storageContext.findRenderObject();
    if (content == null) return;
    final left = box.localToGlobal(Offset.zero, ancestor: content).dx;
    final p = _scroll.position;
    final target =
        (p.pixels + left + box.size.width / 2 - p.viewportDimension / 2).clamp(
          p.minScrollExtent,
          p.maxScrollExtent,
        );
    if (animate && !Motion.reduced(context)) {
      _scroll.animateTo(target, duration: Motion.fast, curve: Motion.standard);
    } else {
      _scroll.jumpTo(target);
    }
  });

  TextStyle _style(int i) {
    final c = context.cc;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final on = i == widget.selected;
    return CcType.caption.copyWith(
      fontWeight: on ? FontWeight.w700 : FontWeight.w600,
      color: on ? (dark ? Brand.nightGround : Colors.white) : c.inkMuted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final scaler = MediaQuery.textScalerOf(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.raised, borderRadius: Corners.mdAll),
      child: LayoutBuilder(
        builder: (context, box) {
          final n = widget.meals.length;
          final slot = box.maxWidth / n;
          final fits = [
            for (var i = 0; i < n; i++)
              (TextPainter(
                    text: TextSpan(
                      text: widget.meals[i],
                      // Bold, the widest a name gets.
                      style: _style(i).copyWith(fontWeight: FontWeight.w700),
                    ),
                    textScaler: scaler,
                    textDirection: Directionality.of(context),
                    maxLines: 1,
                  )..layout()).width +
                  _pad * 2,
          ].every((w) => w <= slot);
          final segments = [
            for (var i = 0; i < n; i++)
              fits ? Expanded(child: _segment(i)) : _segment(i),
          ];
          if (fits) return Row(children: segments);
          return SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            child: Row(children: segments),
          );
        },
      ),
    );
  }

  Widget _segment(int i) {
    final c = context.cc;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final on = i == widget.selected;
    return Semantics(
      key: on ? _selectedKey : null,
      selected: on,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onSelected(i);
        },
        child: AnimatedContainer(
          duration: Motion.of(context, Motion.fast),
          curve: Motion.standard,
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: _pad),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? (dark ? c.accent : c.ink) : Colors.transparent,
            borderRadius: Corners.smAll,
          ),
          child: Text(
            widget.meals[i],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _style(i),
          ),
        ),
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
