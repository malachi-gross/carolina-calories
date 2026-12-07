// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Goals _$GoalsFromJson(Map<String, dynamic> json) => _Goals(
  mode: json['mode'] as String?,
  calories: (json['calories'] as num?)?.toDouble(),
  proteinG: (json['protein_g'] as num?)?.toDouble(),
  carbsG: (json['carbs_g'] as num?)?.toDouble(),
  fatG: (json['fat_g'] as num?)?.toDouble(),
  weightKg: (json['weight_kg'] as num?)?.toDouble(),
  rateKgPerWeek: (json['rate_kg_per_week'] as num?)?.toDouble(),
);

Map<String, dynamic> _$GoalsToJson(_Goals instance) => <String, dynamic>{
  'mode': ?instance.mode,
  'calories': ?instance.calories,
  'protein_g': ?instance.proteinG,
  'carbs_g': ?instance.carbsG,
  'fat_g': ?instance.fatG,
  'weight_kg': ?instance.weightKg,
  'rate_kg_per_week': ?instance.rateKgPerWeek,
};

_Prefs _$PrefsFromJson(Map<String, dynamic> json) => _Prefs(
  units: json['units'] as String? ?? 'imperial',
  hideCalories: json['hide_calories'] as bool? ?? false,
  hideWeight: json['hide_weight'] as bool? ?? false,
  hideGoals: json['hide_goals'] as bool? ?? false,
  diet: json['diet'] == null
      ? const []
      : const StringListConverter().fromJson(json['diet']),
  allergens: json['allergens'] == null
      ? const []
      : const StringListConverter().fromJson(json['allergens']),
  emphasis: json['emphasis'] == null
      ? const []
      : const StringListConverter().fromJson(json['emphasis']),
  notifyFavorites: json['notify_favorites'] as bool? ?? false,
  locationHints: json['location_hints'] as bool? ?? false,
);

Map<String, dynamic> _$PrefsToJson(_Prefs instance) => <String, dynamic>{
  'units': instance.units,
  'hide_calories': instance.hideCalories,
  'hide_weight': instance.hideWeight,
  'hide_goals': instance.hideGoals,
  'diet': ?const StringListConverter().toJson(instance.diet),
  'allergens': ?const StringListConverter().toJson(instance.allergens),
  'emphasis': ?const StringListConverter().toJson(instance.emphasis),
  'notify_favorites': instance.notifyFavorites,
  'location_hints': instance.locationHints,
};

_Tdee _$TdeeFromJson(Map<String, dynamic> json) => _Tdee(
  estimate: (json['estimate'] as num).toDouble(),
  source: json['source'] as String? ?? 'formula',
  updatedAt: const TimestampConverter().fromJson(json['updated_at']),
);

Map<String, dynamic> _$TdeeToJson(_Tdee instance) => <String, dynamic>{
  'estimate': instance.estimate,
  'source': instance.source,
  'updated_at': ?const TimestampConverter().toJson(instance.updatedAt),
};

_UserProfile _$UserProfileFromJson(Map<String, dynamic> json) => _UserProfile(
  displayName: json['display_name'] as String?,
  birthYear: (json['birth_year'] as num?)?.toInt(),
  heightCm: (json['height_cm'] as num?)?.toDouble(),
  sex: json['sex'] as String?,
  activityLevel: json['activity_level'] as String?,
  intent: json['intent'] as String?,
  onboarded: json['onboarded'] as bool? ?? false,
  goals: json['goals'] == null
      ? null
      : Goals.fromJson(json['goals'] as Map<String, dynamic>),
  prefs: json['prefs'] == null
      ? const Prefs()
      : Prefs.fromJson(json['prefs'] as Map<String, dynamic>),
  tdee: json['tdee'] == null
      ? null
      : Tdee.fromJson(json['tdee'] as Map<String, dynamic>),
);

Map<String, dynamic> _$UserProfileToJson(_UserProfile instance) =>
    <String, dynamic>{
      'display_name': ?instance.displayName,
      'birth_year': ?instance.birthYear,
      'height_cm': ?instance.heightCm,
      'sex': ?instance.sex,
      'activity_level': ?instance.activityLevel,
      'intent': ?instance.intent,
      'onboarded': instance.onboarded,
      'goals': ?instance.goals?.toJson(),
      'prefs': instance.prefs.toJson(),
      'tdee': ?instance.tdee?.toJson(),
    };

_Entry _$EntryFromJson(Map<String, dynamic> json) => _Entry(
  id: json['id'] as String? ?? '',
  date: json['date'] as String,
  meal: json['meal'] as String,
  name: json['name'] as String,
  servings: (json['servings'] as num?)?.toDouble() ?? 1,
  calories: (json['calories'] as num?)?.toDouble() ?? 0,
  nutrients: json['nutrients'] == null
      ? const {}
      : const NutrientsConverter().fromJson(json['nutrients']),
  recipeId: json['recipe_id'] as String?,
  location: json['location'] as String?,
  servingSize: json['serving_size'] as String?,
  planned: json['planned'] as bool? ?? false,
  source: json['source'] as String?,
  loggedAt: const TimestampConverter().fromJson(json['logged_at']),
);

Map<String, dynamic> _$EntryToJson(_Entry instance) => <String, dynamic>{
  'date': instance.date,
  'meal': instance.meal,
  'name': instance.name,
  'servings': instance.servings,
  'calories': instance.calories,
  'nutrients': ?const NutrientsConverter().toJson(instance.nutrients),
  'recipe_id': ?instance.recipeId,
  'location': ?instance.location,
  'serving_size': ?instance.servingSize,
  'planned': instance.planned,
  'source': ?instance.source,
  'logged_at': ?const TimestampConverter().toJson(instance.loggedAt),
};

_DayTotals _$DayTotalsFromJson(Map<String, dynamic> json) => _DayTotals(
  id: json['id'] as String? ?? '',
  calories: (json['calories'] as num?)?.toDouble() ?? 0,
  nutrients: json['nutrients'] == null
      ? const {}
      : const NutrientsConverter().fromJson(json['nutrients']),
  partial: json['partial'] == null
      ? const []
      : const StringListConverter().fromJson(json['partial']),
  meals: json['meals'] == null
      ? const {}
      : const NutrientsConverter().fromJson(json['meals']),
  entries: (json['entries'] as num?)?.toInt() ?? 0,
  planned: (json['planned'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$DayTotalsToJson(_DayTotals instance) =>
    <String, dynamic>{
      'calories': instance.calories,
      'nutrients': ?const NutrientsConverter().toJson(instance.nutrients),
      'partial': ?const StringListConverter().toJson(instance.partial),
      'meals': ?const NutrientsConverter().toJson(instance.meals),
      'entries': instance.entries,
      'planned': instance.planned,
    };

_Favorite _$FavoriteFromJson(Map<String, dynamic> json) => _Favorite(
  id: json['id'] as String? ?? '',
  name: json['name'] as String,
  recipeId: json['recipe_id'] as String?,
  location: json['location'] as String?,
  source: json['source'] as String?,
  addedAt: const TimestampConverter().fromJson(json['added_at']),
);

Map<String, dynamic> _$FavoriteToJson(_Favorite instance) => <String, dynamic>{
  'name': instance.name,
  'recipe_id': ?instance.recipeId,
  'location': ?instance.location,
  'source': ?instance.source,
  'added_at': ?const TimestampConverter().toJson(instance.addedAt),
};

_WeighIn _$WeighInFromJson(Map<String, dynamic> json) => _WeighIn(
  id: json['id'] as String? ?? '',
  kg: (json['kg'] as num).toDouble(),
  loggedAt: const TimestampConverter().fromJson(json['logged_at']),
);

Map<String, dynamic> _$WeighInToJson(_WeighIn instance) => <String, dynamic>{
  'kg': instance.kg,
  'logged_at': ?const TimestampConverter().toJson(instance.loggedAt),
};

_CustomFood _$CustomFoodFromJson(Map<String, dynamic> json) => _CustomFood(
  id: json['id'] as String? ?? '',
  name: json['name'] as String,
  calories: (json['calories'] as num).toDouble(),
  nutrients: json['nutrients'] == null
      ? const {}
      : const NutrientsConverter().fromJson(json['nutrients']),
  servingSize: json['serving_size'] as String?,
);

Map<String, dynamic> _$CustomFoodToJson(_CustomFood instance) =>
    <String, dynamic>{
      'name': instance.name,
      'calories': instance.calories,
      'nutrients': ?const NutrientsConverter().toJson(instance.nutrients),
      'serving_size': ?instance.servingSize,
    };
