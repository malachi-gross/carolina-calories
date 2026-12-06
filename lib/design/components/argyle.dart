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

/// The app mark, "Place setting": a plate holding the argyle cluster, with
/// a fork and knife either side, in Carolina Blue on navy. The same painter
/// draws the app icon (see tool/render_icon_test.dart).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 48, this.tile = true});

  final double size;

  /// Draw the navy rounded tile behind it, as on the home screen. Off on
  /// grounds that are already navy (the welcome page).
  final bool tile;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Carolina Calories',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: PlaceSettingPainter(
          ground: tile ? Brand.navy : null,
          cornerRadius: tile ? 0.225 : 0,
        ),
      ),
    );
  }
}

/// Paints the mark in a 100×100 design space scaled to the canvas.
class PlaceSettingPainter extends CustomPainter {
  const PlaceSettingPainter({
    this.ground,
    this.cornerRadius = 0,
    this.inset = 0,
  });

  /// Tile colour; null leaves the canvas clear.
  final Color? ground;

  /// Tile corner radius as a fraction of the side (iOS masks its own).
  final double cornerRadius;

  /// Shrinks the artwork toward the centre, as a fraction of the side
  /// (Android adaptive icons keep art inside the middle 66%).
  final double inset;

  static const plate = Color(0xFFF4F7FB);
  static const rim = Color(0xFFC9DAEC);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    if (ground != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(s * cornerRadius),
        ),
        Paint()..color = ground!,
      );
    }
    canvas
      ..save()
      ..translate(s * inset, s * inset)
      ..scale(s * (1 - 2 * inset) / 100);
    final blue = Paint()..color = Brand.carolina;
    final navy = Paint()..color = Brand.navy;

    canvas
      ..drawCircle(const Offset(50, 51), 29, Paint()..color = plate)
      ..drawCircle(
        const Offset(50, 51),
        23,
        Paint()
          ..color = rim
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    Path d(double cx, double cy) => diamondPath(
      Rect.fromCenter(center: Offset(cx, cy), width: 14, height: 16),
    );
    canvas
      ..drawPath(d(50, 43), blue)
      ..drawPath(d(41.5, 52), navy)
      ..drawPath(d(58.5, 52), navy)
      ..drawPath(d(50, 61), blue);

    // Fork: three tines on a rounded neck and a handle.
    RRect r(double x, double y, double w, double h, double rad) =>
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          Radius.circular(rad),
        );
    for (final x in [10.0, 13.5, 17.0]) {
      canvas.drawRRect(r(x, 24, 2, 15, 1), blue);
    }
    canvas
      ..drawRRect(r(10, 36, 9, 7, 3), blue)
      ..drawRRect(r(13, 42, 3, 36, 1.5), blue);

    // Knife: a curved blade over a straight handle, edge toward the plate.
    final knife = Path()
      ..moveTo(88, 24)
      ..cubicTo(82, 31, 82, 44, 85.5, 50)
      ..lineTo(85.5, 76.5)
      ..quadraticBezierTo(87, 79, 88.5, 76.5)
      ..lineTo(88.5, 24)
      ..close();
    canvas
      ..drawPath(knife, blue)
      ..restore();
  }

  @override
  bool shouldRepaint(PlaceSettingPainter old) =>
      old.ground != ground ||
      old.cornerRadius != cornerRadius ||
      old.inset != inset;
}
