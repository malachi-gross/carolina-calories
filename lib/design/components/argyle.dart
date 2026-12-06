import 'package:flutter/material.dart';

import '../tokens.dart';
import 'diamond.dart';

/// A faint argyle strip for hero headers. Never used as wallpaper.
class ArgyleBand extends StatelessWidget {
  const ArgyleBand({super.key, this.height = 28, this.ground});

  final double height;

  /// Defaults to the theme's navy hero ground.
  final Color? ground;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _ArgylePainter(
            ground ?? context.cc.heroGround,
            context.cc.accent,
          ),
        ),
      ),
    );
  }
}

class _ArgylePainter extends CustomPainter {
  _ArgylePainter(this.ground, this.accent);
  final Color ground, accent;

  @override
  void paint(Canvas canvas, Size size) {
    final t = size.height;
    // The pattern overdraws both ends; keep it inside the band.
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = ground);
    final fill = Paint()..color = accent.withValues(alpha: 0.35);
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.30)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width + t; x += t) {
      canvas.drawPath(diamondPath(Rect.fromLTWH(x, 0, t, t)), fill);
    }
    // Dashed diagonals: the argyle "stitch".
    const dash = 3.0;
    for (var x = -t; x < size.width + t; x += t) {
      for (var i = 0.0; i < t; i += dash * 2) {
        canvas.drawLine(Offset(x + i, i), Offset(x + i + dash, i + dash), line);
        canvas.drawLine(
          Offset(x + t - i, i),
          Offset(x + t - i - dash, i + dash),
          line,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ArgylePainter old) =>
      old.ground != ground || old.accent != accent;
}

/// The app mark: four diamonds, blue top and bottom, ink left and right.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 48, this.sides});

  final double size;

  /// Colour of the left and right diamonds. Defaults to the theme ink.
  final Color? sides;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Carolina Calories',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _MarkPainter(Brand.carolina, sides ?? context.cc.ink),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.blue, this.sides);
  final Color blue, sides;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final q = s / 4;
    Rect at(double cx, double cy) => Rect.fromCenter(
      center: Offset(cx, cy),
      width: s / 2 - 1,
      height: s / 2 - 1,
    );
    canvas
      ..drawPath(diamondPath(at(2 * q, q)), Paint()..color = blue)
      ..drawPath(diamondPath(at(q, 2 * q)), Paint()..color = sides)
      ..drawPath(diamondPath(at(3 * q, 2 * q)), Paint()..color = sides)
      ..drawPath(diamondPath(at(2 * q, 3 * q)), Paint()..color = blue);
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.blue != blue || old.sides != sides;
}
