// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dining.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Location _$LocationFromJson(Map<String, dynamic> json) => _Location(
  slug: json['slug'] as String,
  name: json['name'] as String,
  venue: json['venue'] as String? ?? '',
  url: json['url'] as String? ?? '',
  kind: json['kind'] as String? ?? 'menu',
  active: json['active'] as bool? ?? true,
);

Map<String, dynamic> _$LocationToJson(_Location instance) => <String, dynamic>{
  'slug': instance.slug,
  'name': instance.name,
  'venue': instance.venue,
  'url': instance.url,
  'kind': instance.kind,
  'active': instance.active,
};

_MenuItem _$MenuItemFromJson(Map<String, dynamic> json) => _MenuItem(
  id: json['id'] as String,
  name: json['name'] as String,
  calories: (json['calories'] as num?)?.toDouble(),
  proteinG: (json['protein_g'] as num?)?.toDouble(),
  carbsG: (json['carbs_g'] as num?)?.toDouble(),
  fatG: (json['fat_g'] as num?)?.toDouble(),
  servingSize: json['serving_size'] as String?,
  allergens: json['allergens'] == null
      ? const []
      : const StringListConverter().fromJson(json['allergens']),
  tags: json['tags'] == null
      ? const []
      : const StringListConverter().fromJson(json['tags']),
);

Map<String, dynamic> _$MenuItemToJson(_MenuItem instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'calories': ?instance.calories,
  'protein_g': ?instance.proteinG,
  'carbs_g': ?instance.carbsG,
  'fat_g': ?instance.fatG,
  'serving_size': ?instance.servingSize,
  'allergens': ?const StringListConverter().toJson(instance.allergens),
  'tags': ?const StringListConverter().toJson(instance.tags),
};

_Station _$StationFromJson(Map<String, dynamic> json) => _Station(
  name: json['name'] as String,
  items:
      (json['items'] as List<dynamic>?)
          ?.map((e) => MenuItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$StationToJson(_Station instance) => <String, dynamic>{
  'name': instance.name,
  'items': instance.items.map((e) => e.toJson()).toList(),
};

_Meal _$MealFromJson(Map<String, dynamic> json) => _Meal(
  name: json['name'] as String,
  startsAt: const TimestampConverter().fromJson(json['starts_at']),
  endsAt: const TimestampConverter().fromJson(json['ends_at']),
  stations:
      (json['stations'] as List<dynamic>?)
          ?.map((e) => Station.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$MealToJson(_Meal instance) => <String, dynamic>{
  'name': instance.name,
  'starts_at': ?const TimestampConverter().toJson(instance.startsAt),
  'ends_at': ?const TimestampConverter().toJson(instance.endsAt),
  'stations': instance.stations.map((e) => e.toJson()).toList(),
};

_Menu _$MenuFromJson(Map<String, dynamic> json) => _Menu(
  location: json['location'] as String,
  locationName: json['location_name'] as String? ?? '',
  venue: json['venue'] as String? ?? '',
  date: json['date'] as String,
  closed: json['closed'] as bool? ?? false,
  complete: json['complete'] as bool? ?? true,
  meals:
      (json['meals'] as List<dynamic>?)
          ?.map((e) => Meal.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$MenuToJson(_Menu instance) => <String, dynamic>{
  'location': instance.location,
  'location_name': instance.locationName,
  'venue': instance.venue,
  'date': instance.date,
  'closed': instance.closed,
  'complete': instance.complete,
  'meals': instance.meals.map((e) => e.toJson()).toList(),
};

_Period _$PeriodFromJson(Map<String, dynamic> json) => _Period(
  name: json['name'] as String,
  startsAt: const TimestampConverter().fromJson(json['starts_at']),
  endsAt: const TimestampConverter().fromJson(json['ends_at']),
);

Map<String, dynamic> _$PeriodToJson(_Period instance) => <String, dynamic>{
  'name': instance.name,
  'starts_at': ?const TimestampConverter().toJson(instance.startsAt),
  'ends_at': ?const TimestampConverter().toJson(instance.endsAt),
};

_HoursLocation _$HoursLocationFromJson(Map<String, dynamic> json) =>
    _HoursLocation(
      slug: json['slug'] as String?,
      name: json['name'] as String,
      venue: json['venue'] as String? ?? '',
      url: json['url'] as String? ?? '',
      periods:
          (json['periods'] as List<dynamic>?)
              ?.map((e) => Period.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$HoursLocationToJson(_HoursLocation instance) =>
    <String, dynamic>{
      'slug': ?instance.slug,
      'name': instance.name,
      'venue': instance.venue,
      'url': instance.url,
      'periods': instance.periods.map((e) => e.toJson()).toList(),
    };

_HoursDay _$HoursDayFromJson(Map<String, dynamic> json) => _HoursDay(
  date: json['date'] as String,
  locations:
      (json['locations'] as List<dynamic>?)
          ?.map((e) => HoursLocation.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$HoursDayToJson(_HoursDay instance) => <String, dynamic>{
  'date': instance.date,
  'locations': instance.locations.map((e) => e.toJson()).toList(),
};

_MenuSource _$MenuSourceFromJson(Map<String, dynamic> json) => _MenuSource(
  name: json['name'] as String,
  url: json['url'] as String?,
  asOf: json['as_of'] as String?,
  kind: json['kind'] as String?,
);

Map<String, dynamic> _$MenuSourceToJson(_MenuSource instance) =>
    <String, dynamic>{
      'name': instance.name,
      'url': ?instance.url,
      'as_of': ?instance.asOf,
      'kind': ?instance.kind,
    };

_MenuSection _$MenuSectionFromJson(Map<String, dynamic> json) => _MenuSection(
  name: json['name'] as String,
  items:
      (json['items'] as List<dynamic>?)
          ?.map((e) => MenuItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$MenuSectionToJson(_MenuSection instance) =>
    <String, dynamic>{
      'name': instance.name,
      'items': instance.items.map((e) => e.toJson()).toList(),
    };

_StaticMenu _$StaticMenuFromJson(Map<String, dynamic> json) => _StaticMenu(
  location: json['location'] as String,
  locationName: json['location_name'] as String? ?? '',
  venue: json['venue'] as String? ?? '',
  sections:
      (json['sections'] as List<dynamic>?)
          ?.map((e) => MenuSection.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  source: json['source'] == null
      ? null
      : MenuSource.fromJson(json['source'] as Map<String, dynamic>),
  notes: json['notes'] as String?,
);

Map<String, dynamic> _$StaticMenuToJson(_StaticMenu instance) =>
    <String, dynamic>{
      'location': instance.location,
      'location_name': instance.locationName,
      'venue': instance.venue,
      'sections': instance.sections.map((e) => e.toJson()).toList(),
      'source': ?instance.source?.toJson(),
      'notes': ?instance.notes,
    };

_Recipe _$RecipeFromJson(Map<String, dynamic> json) => _Recipe(
  id: json['id'] as String,
  name: json['name'] as String,
  source: json['source'] as String? ?? 'unc',
  servingSize: json['serving_size'] as String?,
  calories: (json['calories'] as num?)?.toDouble(),
  nutrients: json['nutrients'] == null
      ? const {}
      : const NutrientsConverter().fromJson(json['nutrients']),
  ingredients: json['ingredients'] as String?,
  allergens: json['allergens'] == null
      ? const []
      : const StringListConverter().fromJson(json['allergens']),
  tags: json['tags'] == null
      ? const []
      : const StringListConverter().fromJson(json['tags']),
);

Map<String, dynamic> _$RecipeToJson(_Recipe instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'source': instance.source,
  'serving_size': ?instance.servingSize,
  'calories': ?instance.calories,
  'nutrients': ?const NutrientsConverter().toJson(instance.nutrients),
  'ingredients': ?instance.ingredients,
  'allergens': ?const StringListConverter().toJson(instance.allergens),
  'tags': ?const StringListConverter().toJson(instance.tags),
};
