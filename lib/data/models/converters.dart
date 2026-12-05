import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:json_annotation/json_annotation.dart';

/// Firestore Timestamp ⇄ DateTime. Also accepts DateTime and ISO strings so
/// models can be built in tests without Firestore types.
class TimestampConverter implements JsonConverter<DateTime?, Object?> {
  const TimestampConverter();

  @override
  DateTime? fromJson(Object? v) => switch (v) {
    final Timestamp t => t.toDate(),
    final DateTime d => d,
    final String s => DateTime.tryParse(s),
    final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
    _ => null,
  };

  @override
  Object? toJson(DateTime? d) => d == null ? null : Timestamp.fromDate(d);
}

/// A nutrient map: canonical key → amount. Non-numeric values are dropped,
/// so a missing key always means "unknown".
class NutrientsConverter
    implements JsonConverter<Map<String, double>, Object?> {
  const NutrientsConverter();

  @override
  Map<String, double> fromJson(Object? v) {
    if (v is! Map) return const {};
    return {
      for (final e in v.entries)
        if (e.value is num && e.value is! bool)
          e.key.toString(): (e.value as num).toDouble(),
    };
  }

  @override
  Object? toJson(Map<String, double> m) => m;
}

/// Strings in a list, tolerating nulls and non-strings from older data.
class StringListConverter implements JsonConverter<List<String>, Object?> {
  const StringListConverter();

  @override
  List<String> fromJson(Object? v) => v is List
      ? [
          for (final x in v)
            if (x is String) x,
        ]
      : const [];

  @override
  Object? toJson(List<String> v) => v;
}
