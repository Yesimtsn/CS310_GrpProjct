import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/event.dart';
import 'event_service.dart';

/// Small user settings saved with Shared Preferences so they come back when
/// the app is reopened. Right now: the Home category and date filter.
///
/// Screens use it through Provider (`context.read<SettingsService>()`); they
/// never touch Shared Preferences directly.
///
/// Pass [prefs] from `main()`. Without it (widget tests) the values are only
/// kept in memory.
class SettingsService extends ChangeNotifier {
  static const homeCategoryKey = 'home_category';
  static const homeDateKey = 'home_date';
  static const darkModeKey = 'dark_mode';

  final SharedPreferences? _prefs;

  EventCategory? _homeCategory;
  DateFilter _homeDate = DateFilter.any;
  bool _darkMode = false;

  SettingsService({SharedPreferences? prefs}) : _prefs = prefs {
    _homeCategory = _categoryFromName(prefs?.getString(homeCategoryKey));
    _homeDate = _dateFromName(prefs?.getString(homeDateKey)) ?? DateFilter.any;
    _darkMode = prefs?.getBool(darkModeKey) ?? false;
  }

  /// Last selected category chip on Home. null means "All".
  EventCategory? get homeCategory => _homeCategory;

  /// Last selected date chip on Home.
  DateFilter get homeDate => _homeDate;

  /// Whether the app uses the dark theme.
  bool get darkMode => _darkMode;

  ThemeMode get themeMode => _darkMode ? ThemeMode.dark : ThemeMode.light;

  /// Saves the dark mode choice from the Profile switch.
  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    notifyListeners();
    await _prefs?.setBool(darkModeKey, value);
  }

  /// Remembers the Home filters. A null [category] means "All".
  Future<void> setHomeFilters({
    required EventCategory? category,
    required DateFilter date,
  }) async {
    _homeCategory = category;
    _homeDate = date;
    notifyListeners();

    final prefs = _prefs;
    if (prefs == null) return;
    if (category == null) {
      await prefs.remove(homeCategoryKey);
    } else {
      await prefs.setString(homeCategoryKey, category.name);
    }
    await prefs.setString(homeDateKey, date.name);
  }

  // A missing or unknown saved value falls back to the default instead of
  // crashing (for example after an app update renames a category).
  static EventCategory? _categoryFromName(String? name) {
    for (final c in EventCategory.values) {
      if (c.name == name) return c;
    }
    return null;
  }

  static DateFilter? _dateFromName(String? name) {
    for (final d in DateFilter.values) {
      if (d.name == name) return d;
    }
    return null;
  }
}
