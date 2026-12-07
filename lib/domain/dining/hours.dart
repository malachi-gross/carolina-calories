import '../time/day_key.dart';

enum HallStatus { open, closingSoon, later, closed }

/// A named open period ("Dinner", 5:00–8:00).
class OpenPeriod {
  const OpenPeriod(this.name, this.startsAt, this.endsAt);
  final String name;
  final DateTime startsAt;
  final DateTime endsAt;
}

class HallState {
  const HallState(this.status, {this.current, this.next, this.closesIn});
  final HallStatus status;
  final OpenPeriod? current;
  final OpenPeriod? next;
  final Duration? closesIn;

  /// "Dinner until 8:00", "Lunch until 2:30 · closes in 12 min",
  /// "Dinner at 5:00 pm", "Closed today".
  String get detail {
    switch (status) {
      case HallStatus.open:
        return '${current!.name} until ${clock(current!.endsAt)}';
      case HallStatus.closingSoon:
        final m = closesIn!.inMinutes.clamp(1, 999);
        return '${current!.name} until ${clock(current!.endsAt)} · closes in $m min';
      case HallStatus.later:
        return '${_label(next!.name)} at ${clock(next!.startsAt, period: true)}';
      case HallStatus.closed:
        return 'Closed for the day';
    }
  }

  static String _label(String name) =>
      name.toLowerCase() == 'open' ? 'Opens' : name;
}

/// Campus wall-clock "8:00" or "8:00 pm".
String clock(DateTime t, {bool period = false}) {
  final l = CampusTime.local(t);
  final h = l.hour % 12 == 0 ? 12 : l.hour % 12;
  final m = l.minute.toString().padLeft(2, '0');
  return period ? '$h:$m ${l.hour < 12 ? 'am' : 'pm'}' : '$h:$m';
}

/// Status of a hall at [now] from its periods for the day.
HallState hallState(
  List<OpenPeriod> periods,
  DateTime now, {
  Duration closingSoon = const Duration(minutes: 30),
}) {
  final sorted = [...periods]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  for (final p in sorted) {
    if (!now.isBefore(p.startsAt) && now.isBefore(p.endsAt)) {
      // Back-to-back periods (Lunch → Late Lunch) aren't "closing".
      final next = sorted
          .where((q) => !q.startsAt.isBefore(p.endsAt))
          .firstOrNull;
      final continuous =
          next != null &&
          next.startsAt.difference(p.endsAt) <= const Duration(minutes: 1);
      final left = p.endsAt.difference(now);
      if (left <= closingSoon && !continuous) {
        return HallState(
          HallStatus.closingSoon,
          current: p,
          next: next,
          closesIn: left,
        );
      }
      return HallState(HallStatus.open, current: p, next: next, closesIn: left);
    }
  }
  final next = sorted.where((p) => p.startsAt.isAfter(now)).firstOrNull;
  if (next != null) return HallState(HallStatus.later, next: next);
  return const HallState(HallStatus.closed);
}
