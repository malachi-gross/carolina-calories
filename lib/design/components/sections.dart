import 'package:flutter/material.dart';

import '../tokens.dart';
import '../type.dart';
import 'diamond.dart';

/// Caps overline used for groups: "OPEN NOW", "THE KITCHEN TABLE".
class SectionLabel extends StatelessWidget {
  const SectionLabel(
    this.text, {
    super.key,
    this.trailing,
    this.bullet = false,
    this.padding = const EdgeInsets.fromLTRB(4, Space.lg, 4, Space.sm),
  });

  final String text;
  final String? trailing;
  final bool bullet;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Padding(
      padding: padding,
      child: Semantics(
        header: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (bullet) ...[
              Diamond(color: c.accent, size: 9),
              const SizedBox(width: Space.sm),
            ],
            Expanded(
              child: Text(
                text.toUpperCase(),
                style: CcType.label.copyWith(color: c.inkMuted),
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: CcType.caption.copyWith(color: c.inkMuted),
              ),
          ],
        ),
      ),
    );
  }
}

/// A grouped list on a surface card, with hairlines between rows.
class CcCard extends StatelessWidget {
  const CcCard({
    super.key,
    required this.children,
    this.dividers = true,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.dashed = false,
  });

  final List<Widget> children;
  final bool dividers;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  /// Ghost style for planned things.
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0 && dividers) {
        rows.add(Divider(height: 1, color: c.line.withValues(alpha: 0.7)));
      }
      rows.add(children[i]);
    }
    final content = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
    if (dashed) {
      return CustomPaint(
        foregroundPainter: _DashedBorder(c.closed),
        child: Material(
          color: c.accent.withValues(alpha: 0.05),
          borderRadius: Corners.mdAll,
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, child: content),
        ),
      );
    }
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Corners.mdAll,
        side: BorderSide(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

class _DashedBorder extends CustomPainter {
  _DashedBorder(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.75),
          const Radius.circular(Corners.md),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.color != color;
}

/// Friendly empty state with an outlined diamond cluster.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, this.body, this.action});

  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.xxl,
        vertical: Space.xxxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              children: [
                Positioned(
                  left: 14,
                  top: 0,
                  child: Diamond(color: c.accent, size: 28),
                ),
                Positioned(
                  left: 0,
                  top: 14,
                  child: Diamond(color: c.closed, size: 28, outline: true),
                ),
                Positioned(
                  left: 28,
                  top: 14,
                  child: Diamond(color: c.closed, size: 28, outline: true),
                ),
                Positioned(
                  left: 14,
                  top: 28,
                  child: Diamond(color: c.closed, size: 28, outline: true),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.lg),
          Text(
            title,
            style: CcType.title.copyWith(color: c.ink),
            textAlign: TextAlign.center,
          ),
          if (body != null) ...[
            const SizedBox(height: Space.sm),
            Text(
              body!,
              style: CcType.callout.copyWith(color: c.inkMuted),
              textAlign: TextAlign.center,
            ),
          ],
          if (action != null) ...[const SizedBox(height: Space.xl), action!],
        ],
      ),
    );
  }
}
