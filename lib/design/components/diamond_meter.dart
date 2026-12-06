import 'package:flutter/material.dart';

import '../tokens.dart';
import '../type.dart';
import 'diamond.dart';

/// One quarter of the [DiamondMeter].
@immutable
class MeterSegment {
  const MeterSegment({
    required this.fraction,
    required this.color,
    this.value,
    this.caption,
  });

  /// 0..1 of the target. Null means unknown or hidden: the diamond stays empty.
  /// Values over 1 draw full; going over is just a number, never a warning.
  final double? fraction;
  final Color color;

  /// Text in the middle of the diamond, e.g. "1,240".
  final String? value;

  /// Small caps under the value, e.g. "KCAL".
  final String? caption;
}

/// The signature visual: an argyle cluster of four diamonds that fill from
/// the bottom as the day goes. Top, left, right, bottom.
class DiamondMeter extends StatelessWidget {
  const DiamondMeter({
    super.key,
    required this.segments,
    this.size = 288,
    this.showLabels = true,
    this.semanticLabel,
  }) : assert(segments.length == 4);

  final List<MeterSegment> segments;
  final double size;
  final bool showLabels;
  final String? semanticLabel;

  /// Convenience for the standard kcal / protein / carbs / fat layout.
  factory DiamondMeter.macros(
    BuildContext context, {
    Key? key,
    required double? kcal,
    required double? protein,
    required double? carbs,
    required double? fat,
    double? kcalTarget,
    double? proteinTarget,
    double? carbsTarget,
    double? fatTarget,
    double size = 288,
    bool showLabels = true,
    bool hideCalories = false,
  }) {
    final c = context.cc;
    double? frac(double? v, double? t) =>
        (v == null || t == null || t <= 0) ? null : v / t;
    String num(double? v, [String unit = '']) =>
        v == null ? '—' : '${_group(v.round())}$unit';
    return DiamondMeter(
      key: key,
      size: size,
      showLabels: showLabels,
      semanticLabel: [
        if (!hideCalories) 'Calories ${num(kcal)} of ${num(kcalTarget)}',
        'Protein ${num(protein)} of ${num(proteinTarget)} grams',
        'Carbs ${num(carbs)} of ${num(carbsTarget)} grams',
        'Fat ${num(fat)} of ${num(fatTarget)} grams',
      ].join('. '),
      segments: [
        hideCalories
            ? MeterSegment(fraction: null, color: c.kcal, caption: 'DAY')
            : MeterSegment(
                fraction: frac(kcal, kcalTarget),
                color: c.kcal,
                value: num(kcal),
                caption: 'KCAL',
              ),
        MeterSegment(
          fraction: frac(protein, proteinTarget),
          color: c.protein,
          value: num(protein, 'g'),
          caption: 'PROTEIN',
        ),
        MeterSegment(
          fraction: frac(carbs, carbsTarget),
          color: c.carbs,
          value: num(carbs, 'g'),
          caption: 'CARBS',
        ),
        MeterSegment(
          fraction: frac(fat, fatTarget),
          color: c.fat,
          value: num(fat, 'g'),
          caption: 'FAT',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final targets = [
      for (final s in segments) (s.fraction ?? 0).clamp(0.0, 1.0),
    ];
    return Semantics(
      label: semanticLabel,
      image: true,
      excludeSemantics: true,
      child: TweenAnimationBuilder<List<double>>(
        tween: _ListTween(end: targets),
        duration: Motion.of(context, Motion.slow),
        curve: Motion.standard,
        builder: (context, fractions, _) => CustomPaint(
          size: Size.square(size),
          painter: _MeterPainter(
            segments: segments,
            fractions: fractions,
            showLabels: showLabels,
            ink: c.ink,
            muted: c.inkMuted,
            halo: Theme.of(context).scaffoldBackgroundColor,
            tintBase: c.surface,
            brightness: Theme.of(context).brightness,
          ),
        ),
      ),
    );
  }
}

String _group(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

class _ListTween extends Tween<List<double>> {
  _ListTween({required List<double> end})
    : super(begin: List.filled(end.length, 0), end: end);

  @override
  List<double> lerp(double t) {
    final b = begin!, e = end!;
    return [
      for (var i = 0; i < e.length; i++)
        (i < b.length ? b[i] : 0) + (e[i] - (i < b.length ? b[i] : 0)) * t,
    ];
  }
}

class _MeterPainter extends CustomPainter {
  _MeterPainter({
    required this.segments,
    required this.fractions,
    required this.showLabels,
    required this.ink,
    required this.muted,
    required this.halo,
    required this.tintBase,
    required this.brightness,
  });

  final List<MeterSegment> segments;
  final List<double> fractions;
  final bool showLabels;
  final Color ink, muted, halo, tintBase;
  final Brightness brightness;

  /// Centres and half-diagonal of the four diamonds in a rotated 2×2 grid.
  static (List<Offset>, double) layout(double s) {
    final gap = (s * 0.018).clamp(2.0, 6.0);
    final c = s / 2;
    final r = (s / 2 - gap) / 2;
    final d = r + gap / 2;
    return (
      [Offset(c, c - d), Offset(c - d, c), Offset(c + d, c), Offset(c, c + d)],
      r,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final (centers, r) = layout(size.shortestSide);
    final tintAlpha = brightness == Brightness.light ? 0.16 : 0.22;
    for (var i = 0; i < 4; i++) {
      final seg = segments[i];
      final rect = Rect.fromCircle(center: centers[i], radius: r);
      final path = diamondPath(rect);
      canvas.drawPath(
        path,
        Paint()
          ..color = Color.alphaBlend(
            seg.color.withValues(alpha: tintAlpha),
            tintBase,
          ),
      );
      final f = fractions[i];
      if (f > 0) {
        canvas.save();
        canvas.clipPath(path);
        canvas.drawRect(
          Rect.fromLTRB(
            rect.left,
            rect.bottom - rect.height * f,
            rect.right,
            rect.bottom,
          ),
          Paint()..color = seg.color,
        );
        canvas.restore();
      }
      if (showLabels) _label(canvas, centers[i], r, seg);
    }
  }

  void _label(Canvas canvas, Offset c, double r, MeterSegment seg) {
    final numSize = r * 0.30;
    final capSize = (r * 0.12).clamp(8.0, 12.0);
    TextPainter tp(String text, TextStyle style, {bool stroke = false}) {
      final s = stroke
          ? style.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = numSize * 0.16
                ..strokeJoin = StrokeJoin.round
                ..color = halo.withValues(alpha: 0.85),
              color: null,
            )
          : style;
      return TextPainter(
        text: TextSpan(text: text, style: s),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout();
    }

    final numStyle = CcType.number.copyWith(
      fontSize: numSize,
      color: ink,
      fontVariations: const [
        FontVariation('wght', 820),
        FontVariation('wdth', 112),
      ],
    );
    final capStyle = CcType.label.copyWith(
      fontSize: capSize,
      color: muted,
      letterSpacing: capSize * 0.12,
    );

    final hasValue = seg.value != null;
    final value = hasValue ? tp(seg.value!, numStyle) : null;
    final cap = seg.caption != null ? tp(seg.caption!, capStyle) : null;
    final total = (value?.height ?? 0) + (cap?.height ?? 0);
    var y = c.dy - total / 2;
    if (value != null) {
      final o = Offset(c.dx - value.width / 2, y);
      tp(seg.value!, numStyle, stroke: true).paint(canvas, o);
      value.paint(canvas, o);
      y += value.height;
    }
    if (cap != null) {
      final o = Offset(c.dx - cap.width / 2, y);
      tp(seg.caption!, capStyle, stroke: true).paint(canvas, o);
      cap.paint(canvas, o);
    }
  }

  @override
  bool shouldRepaint(_MeterPainter old) =>
      old.fractions != fractions ||
      old.segments != segments ||
      old.ink != ink ||
      old.halo != halo;
}
