import 'package:flutter/material.dart';

/// Menu type for a location
enum MenuType {
  /// Daily menus fetched from Firebase (Carolina Dining locations)
  daily,

  /// Static menus for chain restaurants (Chick-fil-A, Subway, etc.)
  static,
}

/// Data class representing a dining location
class LocationData {
  final String title;
  final String location;
  final String urlIdentifier;
  final IconData icon;
  final MenuType menuType;

  const LocationData(
    this.title,
    this.location,
    this.urlIdentifier,
    this.icon, {
    this.menuType = MenuType.daily,
  });

  bool get isStatic => menuType == MenuType.static;
}

/// All campus dining locations organized by area
class CampusLocations {
  static const List<LocationData> lenoirHall = [
    LocationData(
      'Top of Lenoir',
      'Lenoir Hall',
      'top-of-lenoir',
      Icons.restaurant_sharp,
    ),
    LocationData(
      'Chick-fil-A',
      'Lenoir Hall',
      'chick-fil-a',
      Icons.fastfood,
      menuType: MenuType.static,
    ),
    LocationData(
      'Alpaca Chicken',
      'Lenoir Hall',
      'alpaca-chicken',
      Icons.fastfood,
      menuType: MenuType.static,
    ),
    LocationData(
      'Mediterranean Deli',
      'Lenoir Hall',
      'mediterranean-deli',
      Icons.food_bank,
    ),
    LocationData(
      'La Farm Bakery',
      'Lenoir Hall',
      'la-farm-bakery-2',
      Icons.local_dining,
    ),
    LocationData(
      'The Scoop',
      'Lenoir Hall',
      'the-scoop',
      Icons.icecream_rounded,
    ),
    LocationData(
      'Bandidos',
      'Lenoir Hall',
      'bandidos-3',
      Icons.restaurant,
    ),
    LocationData(
      'CholaNad',
      'Lenoir Hall',
      'cholanad',
      Icons.fastfood,
    ),
  ];

  static const List<LocationData> chaseHall = [
    LocationData(
      'Chase',
      'Chase Hall',
      'chase',
      Icons.restaurant_menu,
    ),
    LocationData(
      'Subway',
      'Rams Market',
      'subway',
      Icons.subway,
      menuType: MenuType.static,
    ),
  ];

  static const List<LocationData> carolinaUnion = [
    LocationData(
      'Bojangles',
      'Carolina Union',
      'bojangles',
      Icons.takeout_dining,
      menuType: MenuType.static,
    ),
    LocationData(
      'First Draft Deli',
      'Carolina Union',
      'first-draft-deli',
      Icons.bakery_dining_sharp,
    ),
  ];

  static const List<LocationData> kenanFlagler = [
    LocationData(
      'Mediterranean Deli',
      'McColl Cafe',
      'mediterranean-deli-2',
      Icons.food_bank,
    ),
    LocationData(
      'McColl Grill',
      'McColl Cafe',
      'mccoll-grill',
      Icons.fastfood,
    ),
    LocationData(
      'The Corner Cafe',
      'McColl Cafe',
      'the-corner-cafe',
      Icons.local_grocery_store,
    ),
    LocationData(
      'Grab & Go',
      'McColl Cafe',
      'grab-go',
      Icons.local_cafe,
    ),
  ];

  static const List<LocationData> beachCafe = [
    LocationData(
      'Italian Pizzeria III',
      'Brinkhous-Bullitt Building: The Beach Cafe',
      'italian-pizzeria-iii-2',
      Icons.restaurant,
    ),
    LocationData(
      'Beach Grille',
      'Brinkhous-Bullitt Building: The Beach Cafe',
      '1-5-0-2',
      Icons.local_cafe,
    ),
  ];

  static const List<LocationData> otherLocations = [
    LocationData(
      'Blue Ram',
      'Campus Y',
      'blue-ram',
      Icons.local_cafe,
    ),
    LocationData(
      'Law Bar',
      'UNC School of Law',
      'law-bar',
      Icons.gavel,
    ),
  ];

  /// All locations combined for easy iteration
  static List<LocationData> get allLocations => [
        ...lenoirHall,
        ...chaseHall,
        ...carolinaUnion,
        ...kenanFlagler,
        ...beachCafe,
        ...otherLocations,
      ];

  /// Get location by URL identifier
  static LocationData? getByUrlIdentifier(String urlIdentifier) {
    try {
      return allLocations.firstWhere(
        (loc) => loc.urlIdentifier == urlIdentifier,
      );
    } catch (_) {
      return null;
    }
  }

  /// Get location by display title
  static LocationData? getByTitle(String title) {
    try {
      return allLocations.firstWhere(
        (loc) => loc.title == title,
      );
    } catch (_) {
      return null;
    }
  }
}
