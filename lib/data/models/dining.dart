import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/time/day_key.dart';
import 'converters.dart';

part 'dining.freezed.dart';
part 'dining.g.dart';

/// `locations/{slug}`
@freezed
abstract class Location with _$Location {
  const factory Location({
    required String slug,
    required String name,
    @Default('') String venue,
    @Default('') String url,
    @Default('menu') String kind,
    @Default(true) bool active,
  }) = _Location;

  factory Location.fromJson(Map<String, dynamic> json) =>
      _$LocationFromJson(json);
}

/// One item on a hall menu (a summary; full nutrition is in `recipes/`).
@freezed
abstract class MenuItem with _$MenuItem {
  const factory MenuItem({
    required String id,
    required String name,
    double? calories,
    double? proteinG,
    double? carbsG,
    double? fatG,
    String? servingSize,
    @StringListConverter() @Default([]) List<String> allergens,
    @StringListConverter() @Default([]) List<String> tags,
  }) = _MenuItem;

  factory MenuItem.fromJson(Map<String, dynamic> json) =>
      _$MenuItemFromJson(json);
}

@freezed
abstract class Station with _$Station {
  const factory Station({
    required String name,
    @Default([]) List<MenuItem> items,
  }) = _Station;

  factory Station.fromJson(Map<String, dynamic> json) =>
      _$StationFromJson(json);
}

@freezed
abstract class Meal with _$Meal {
  const Meal._();

  const factory Meal({
    required String name,
    @TimestampConverter() DateTime? startsAt,
    @TimestampConverter() DateTime? endsAt,
    @Default([]) List<Station> stations,
  }) = _Meal;

  factory Meal.fromJson(Map<String, dynamic> json) => _$MealFromJson(json);

  int get itemCount => stations.fold(0, (a, s) => a + s.items.length);

  bool isOnAt(DateTime t) =>
      startsAt != null &&
      endsAt != null &&
      !t.isBefore(startsAt!) &&
      t.isBefore(endsAt!);
}

/// `menus/{slug}_{date}`
@freezed
abstract class Menu with _$Menu {
  const Menu._();

  const factory Menu({
    required String location,
    @Default('') String locationName,
    @Default('') String venue,
    required String date,
    @Default(false) bool closed,
    @Default(true) bool complete,
    @Default([]) List<Meal> meals,
  }) = _Menu;

  factory Menu.fromJson(Map<String, dynamic> json) => _$MenuFromJson(json);

  DayKey get day => DayKey.parse(date);

  static String docId(String slug, DayKey day) => '${slug}_${day.id}';
}

@freezed
abstract class Period with _$Period {
  const factory Period({
    required String name,
    @TimestampConverter() DateTime? startsAt,
    @TimestampConverter() DateTime? endsAt,
  }) = _Period;

  factory Period.fromJson(Map<String, dynamic> json) => _$PeriodFromJson(json);
}

@freezed
abstract class HoursLocation with _$HoursLocation {
  const factory HoursLocation({
    String? slug,
    required String name,
    @Default('') String venue,
    @Default('') String url,
    @Default([]) List<Period> periods,
  }) = _HoursLocation;

  factory HoursLocation.fromJson(Map<String, dynamic> json) =>
      _$HoursLocationFromJson(json);
}

/// `hours/{date}`
@freezed
abstract class HoursDay with _$HoursDay {
  const factory HoursDay({
    required String date,
    @Default([]) List<HoursLocation> locations,
  }) = _HoursDay;

  factory HoursDay.fromJson(Map<String, dynamic> json) =>
      _$HoursDayFromJson(json);
}

@freezed
abstract class MenuSource with _$MenuSource {
  const factory MenuSource({
    required String name,
    String? url,
    String? asOf,

    /// "estimate" when the chain publishes no nutrition and the numbers are
    /// best guesses (Alpaca); absent otherwise.
    String? kind,
  }) = _MenuSource;

  factory MenuSource.fromJson(Map<String, dynamic> json) =>
      _$MenuSourceFromJson(json);
}

@freezed
abstract class MenuSection with _$MenuSection {
  const factory MenuSection({
    required String name,
    @Default([]) List<MenuItem> items,
  }) = _MenuSection;

  factory MenuSection.fromJson(Map<String, dynamic> json) =>
      _$MenuSectionFromJson(json);
}

/// `static_menus/{slug}`: chains (Subway, Bojangles, Chick-fil-A).
@freezed
abstract class StaticMenu with _$StaticMenu {
  const factory StaticMenu({
    required String location,
    @Default('') String locationName,
    @Default('') String venue,
    @Default([]) List<MenuSection> sections,
    MenuSource? source,
    String? notes,
  }) = _StaticMenu;

  factory StaticMenu.fromJson(Map<String, dynamic> json) =>
      _$StaticMenuFromJson(json);
}

/// `recipes/{id}`
@freezed
abstract class Recipe with _$Recipe {
  const factory Recipe({
    required String id,
    required String name,
    @Default('unc') String source,
    String? servingSize,
    double? calories,
    @NutrientsConverter() @Default({}) Map<String, double> nutrients,
    String? ingredients,
    @StringListConverter() @Default([]) List<String> allergens,
    @StringListConverter() @Default([]) List<String> tags,
  }) = _Recipe;

  factory Recipe.fromJson(Map<String, dynamic> json) => _$RecipeFromJson(json);
}
