import 'package:intl/intl.dart';

final _int = NumberFormat.decimalPattern('en_US');

/// "1,240" or "—" when unknown.
String formatKcal(double? kcal) =>
    kcal == null ? '—' : _int.format(kcal.round());

/// "32g", "0.5g" or "—" when unknown.
String formatGrams(double? g) {
  if (g == null) return '—';
  if (g >= 10 || g == g.roundToDouble()) return '${g.round()}g';
  return '${g.toStringAsFixed(1)}g';
}

/// "1 serving", "1½ servings", "½ serving".
String formatServings(double s) {
  final quarters = (s * 4).round();
  final whole = quarters ~/ 4;
  const glyphs = ['', '¼', '½', '¾'];
  final n = '${whole == 0 ? '' : whole}${glyphs[quarters % 4]}';
  return '${n.isEmpty ? '0' : n} ${quarters <= 4 ? 'serving' : 'servings'}';
}

/// "8:00" / "10:00 pm": the period is dropped when [compact] and it's obvious.
String formatClock(DateTime t, {bool withPeriod = true}) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  final p = t.hour < 12 ? 'am' : 'pm';
  return withPeriod ? '$h:$m $p' : '$h:$m';
}
