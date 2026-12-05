import 'package:flutter/material.dart';

import '../../domain/dining/hours.dart';
import '../tokens.dart';

/// A square rotated 45°: the shape language of the app.
Path diamondPath(Rect r) {
  final c = r.center;
  return Path()
    ..moveTo(c.dx, r.top)
    ..lineTo(r.right, c.dy)
    ..lineTo(c.dx, r.bottom)
    ..lineTo(r.left, c.dy)
    ..close();
}

class DiamondBorder extends ShapeBorder {
  const DiamondBorder();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      diamondPath(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      diamondPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

/// A single diamond. [outline] draws a stroke instead of a fill.
class Diamond extends StatelessWidget {
  const Diamond({
    super.key,
    required this.color,
    this.size = 10,
    this.outline = false,
  });

  final Color color;
  final double size;
  final bool outline;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _DiamondPainter(color, outline),
    );
  }
}

class _DiamondPainter extends CustomPainter {
  _DiamondPainter(this.color, this.outline);
  final Color color;
  final bool outline;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = outline ? 1.5 : 0.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawPath(
      diamondPath(rect),
      Paint()
        ..color = color
        ..isAntiAlias = true
        ..style = outline ? PaintingStyle.stroke : PaintingStyle.fill
        ..strokeWidth = stroke
        ..strokeJoin = StrokeJoin.miter,
    );
  }

  @override
  bool shouldRepaint(_DiamondPainter old) =>
      old.color != color || old.outline != outline;
}

/// Live status of a hall: filled green open, amber closing soon,
/// outlined blue later today, faint closed.
class StatusDiamond extends StatelessWidget {
  const StatusDiamond(this.status, {super.key, this.size = 12});

  final HallStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final (color, outline, label) = switch (status) {
      HallStatus.open => (c.open, false, 'Open'),
      HallStatus.closingSoon => (c.closingSoon, false, 'Closing soon'),
      HallStatus.later => (c.accent, true, 'Opens later'),
      HallStatus.closed => (c.closed, true, 'Closed'),
    };
    return Semantics(
      label: label,
      child: Diamond(color: color, size: size, outline: outline),
    );
  }
}
