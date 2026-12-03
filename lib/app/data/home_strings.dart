import 'package:get/get.dart';

import 'app_strings.dart';

/// Copy for the main shell, Home tab, View More, Search and Favourites.
class HomeStrings {
  HomeStrings._();

  static String get dynamicIsland => ('Dynamic Island').tr;
  static String get customize => ('Customize').tr;

  // Bottom nav
  static String get navHome => ('Home').tr;
  static String get navCustomize => ('Customize').tr;
  static String get navSetting => ('Setting').tr;

  // Exit sheet
  static String get exitTitle => ('Exit app?').tr;
  static String get exitMessage => ('Are you sure you want to leave ${AppStrings.appName}?').tr;
  static String get exitCancel => ('Back to App').tr;
  static String get exitConfirm => ('Exit').tr;

  // Search
  static String get searchTitle => ('Search Template').tr;
  static String get searchHint => ('Tap to Search').tr;
  static String get mostSearched => ('Most Searched 🔥').tr;
  static String get recommend => ('Recommend').tr;
  static String get results => ('Results').tr;
  static String get noResultsTitle => ('Nothing found').tr;
  static String get noResultsBody => ('Try another keyword like Cute, Animal or Food.').tr;

  /// Extra "Most Searched" tags → the category they open (keeps every chip useful).
  /// Add real tag data when the remote catalog lands.
  static const searchAliases = <String, String>{
    'Heart': 'cute',
    'Kawaii': 'cute',
    'Pets': 'animal',
    'Spooky': 'halloween',
    'Sport': 'football',
    'Music': 'kpop',
    'Snacks': 'food',
  };

  // Favourites
  static String get favoritesTitle => ('Favourites').tr;
  static String get noFavoritesTitle => ('No favourites yet').tr;
  static String get noFavoritesBody => ('Tap ♡ on any battery to keep it here.').tr;
}
