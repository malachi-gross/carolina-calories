import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The campus clock. Every "which day is it" question is answered in
/// Chapel Hill time, wherever the phone is.
abstract final class CampusTime {
  static final tz.Location location = () {
    tzdata.initializeTimeZones();
    return tz.getLocation('America/New_York');
  }();

  static tz.TZDateTime now([DateTime? at]) =>
      tz.TZDateTime.from(at ?? DateTime.now(), location);

  /// [instant] as campus wall-clock time.
  static tz.TZDateTime local(DateTime instant) =>
      tz.TZDateTime.from(instant, location);
}

/// A calendar day on campus, `yyyy-mm-dd`. The only way the app names days:
/// no `subtract(Duration(days: 1))`, which breaks across DST.
class DayKey implements Comparable<DayKey> {
  const DayKey(this.year, this.month, this.day);

  /// The campus day containing [instant].
  factory DayKey.of(DateTime instant) {
    final t = CampusTime.local(instant);
    return DayKey(t.year, t.month, t.day);
  }

  factory DayKey.today([DateTime? now]) => DayKey.of(now ?? DateTime.now());

  factory DayKey.parse(String id) {
    final m = _pattern.firstMatch(id);
    if (m == null) throw FormatException('Not a day key', id);
    return DayKey.normalized(
      int.parse(m[1]!),
      int.parse(m[2]!),
      int.parse(m[3]!),
    );
  }

  static DayKey? tryParse(String? id) {
    if (id == null || !_pattern.hasMatch(id)) return null;
    return DayKey.parse(id);
  }

  /// Rolls overflowing months and days (Jan 32 → Feb 1).
  factory DayKey.normalized(int y, int m, int d) {
    final u = DateTime.utc(y, m, d);
    return DayKey(u.year, u.month, u.day);
  }

  static final _pattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  final int year, month, day;

  String get id =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  DateTime get _utc => DateTime.utc(year, month, day);

  DayKey addDays(int n) => DayKey.normalized(year, month, day + n);

  /// Whole days from this to [other] (negative if [other] is earlier).
  int daysUntil(DayKey other) => other._utc.difference(_utc).inDays;

  /// 1 = Monday … 7 = Sunday.
  int get weekday => _utc.weekday;

  /// Campus midnight at the start of this day.
  tz.TZDateTime get start =>
      tz.TZDateTime(CampusTime.location, year, month, day);

  /// Campus midnight at the start of the next day.
  tz.TZDateTime get end => addDays(1).start;

  bool contains(DateTime instant) => DayKey.of(instant) == this;

  bool isBefore(DayKey o) => compareTo(o) < 0;
  bool isAfter(DayKey o) => compareTo(o) > 0;

  /// Days from [from] to [to], inclusive.
  static Iterable<DayKey> range(DayKey from, DayKey to) sync* {
    for (var d = from; !d.isAfter(to); d = d.addDays(1)) {
      yield d;
    }
  }

  /// Time until the next campus midnight after [now].
  static Duration untilRollover([DateTime? now]) {
    final n = now ?? DateTime.now();
    return DayKey.of(n).end.difference(n);
  }

  @override
  int compareTo(DayKey other) => id.compareTo(other.id);

  @override
  bool operator ==(Object other) =>
      other is DayKey &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => id;
}
