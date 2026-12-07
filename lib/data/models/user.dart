import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/food/dietary.dart';
import '../../domain/nutrition/energy.dart';
import '../../domain/nutrition/goals.dart';
import '../../domain/nutrition/totals.dart';
import '../../domain/time/day_key.dart';
import 'converters.dart';

part 'user.freezed.dart';
part 'user.g.dart';

enum Intent { browse, track, goal }

@freezed
abstract class Goals with _$Goals {
  const Goals._();

  const factory Goals({
    String? mode,
    double? calories,
    double? proteinG,
    double? carbsG,
    double? fatG,
    double? weightKg,
    double? rateKgPerWeek,
  }) = _Goals;

  factory Goals.fromJson(Map<String, dynamic> json) => _$GoalsFromJson(json);

  GoalMode get goalMode => GoalMode.fromKey(mode);
}

@freezed
abstract class Prefs with _$Prefs {
  const Prefs._();

  const factory Prefs({
    @Default('imperial') String units,
    @Default(false) bool hideCalories,
    @Default(false) bool hideWeight,
    @Default(false) bool hideGoals,
    @StringListConverter() @Default([]) List<String> diet,
    @StringListConverter() @Default([]) List<String> allergens,

    /// [Emphasis] keys: what picks lean toward.
    @StringListConverter() @Default([]) List<String> emphasis,
    @Default(false) bool notifyFavorites,
    @Default(false) bool locationHints,
  }) = _Prefs;

  factory Prefs.fromJson(Map<String, dynamic> json) => _$PrefsFromJson(json);

  bool get metric => units == 'metric';
  List<Diet> get diets => [for (final d in diet) ?Diet.fromKey(d)];
  List<Allergen> get avoid => [for (final a in allergens) ?Allergen.fromKey(a)];
  List<Emphasis> get leanings => [
    for (final e in emphasis) ?Emphasis.fromKey(e),
  ];
}

@freezed
abstract class Tdee with _$Tdee {
  const factory Tdee({
    required double estimate,
    @Default('formula') String source,
    @TimestampConverter() DateTime? updatedAt,
  }) = _Tdee;

  factory Tdee.fromJson(Map<String, dynamic> json) => _$TdeeFromJson(json);
}

/// `users/{uid}`
@freezed
abstract class UserProfile with _$UserProfile {
  const UserProfile._();

  const factory UserProfile({
    String? displayName,
    int? birthYear,
    double? heightCm,
    String? sex,
    String? activityLevel,
    String? intent,
    @Default(false) bool onboarded,
    Goals? goals,
    @Default(Prefs()) Prefs prefs,
    Tdee? tdee,
  }) = _UserProfile;

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      _$UserProfileFromJson(json);

  Sex get sexValue => Sex.fromKey(sex);
  ActivityLevel get activity => ActivityLevel.fromKey(activityLevel);
  Intent get intentValue => Intent.values.firstWhere(
    (i) => i.name == intent,
    orElse: () => Intent.browse,
  );
}

/// `users/{uid}/entries/{id}`. Nutrition is a per-serving snapshot.
@freezed
abstract class Entry with _$Entry implements NutritionSource {
  const Entry._();

  const factory Entry({
    @JsonKey(includeToJson: false) @Default('') String id,
    required String date,
    required String meal,
    required String name,
    @Default(1) double servings,
    @Default(0) double calories,
    @NutrientsConverter() @Default({}) Map<String, double> nutrients,
    String? recipeId,
    String? location,
    String? servingSize,
    @Default(false) bool planned,
    String? source,
    @TimestampConverter() DateTime? loggedAt,
  }) = _Entry;

  factory Entry.fromJson(Map<String, dynamic> json) => _$EntryFromJson(json);

  DayKey get day => DayKey.parse(date);
  double get totalCalories => calories * servings;
}

/// `users/{uid}/days/{date}`: server-written totals of eaten entries.
@freezed
abstract class DayTotals with _$DayTotals {
  const DayTotals._();

  const factory DayTotals({
    @JsonKey(includeToJson: false) @Default('') String id,
    @Default(0) double calories,
    @NutrientsConverter() @Default({}) Map<String, double> nutrients,
    @StringListConverter() @Default([]) List<String> partial,
    @NutrientsConverter() @Default({}) Map<String, double> meals,
    @Default(0) int entries,
    @Default(0) int planned,
  }) = _DayTotals;

  factory DayTotals.fromJson(Map<String, dynamic> json) =>
      _$DayTotalsFromJson(json);

  DayKey get day => DayKey.parse(id);
}

/// `users/{uid}/favorites/{id}`
@freezed
abstract class Favorite with _$Favorite {
  const factory Favorite({
    @JsonKey(includeToJson: false) @Default('') String id,
    required String name,
    String? recipeId,
    String? location,
    String? source,
    @TimestampConverter() DateTime? addedAt,
  }) = _Favorite;

  factory Favorite.fromJson(Map<String, dynamic> json) =>
      _$FavoriteFromJson(json);
}

/// `users/{uid}/weights/{date}`
@freezed
abstract class WeighIn with _$WeighIn {
  const WeighIn._();

  const factory WeighIn({
    @JsonKey(includeToJson: false) @Default('') String id,
    required double kg,
    @TimestampConverter() DateTime? loggedAt,
  }) = _WeighIn;

  factory WeighIn.fromJson(Map<String, dynamic> json) =>
      _$WeighInFromJson(json);

  DayKey get day => DayKey.parse(id);
}

/// `users/{uid}/custom_foods/{id}`
@freezed
abstract class CustomFood with _$CustomFood {
  const factory CustomFood({
    @JsonKey(includeToJson: false) @Default('') String id,
    required String name,
    required double calories,
    @NutrientsConverter() @Default({}) Map<String, double> nutrients,
    String? servingSize,
  }) = _CustomFood;

  factory CustomFood.fromJson(Map<String, dynamic> json) =>
      _$CustomFoodFromJson(json);
}
