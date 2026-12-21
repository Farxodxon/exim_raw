// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mavzu rejimini (system / light / dark) boshqaradi va saqlaydi.
class ThemeController extends ChangeNotifier {
  static final ThemeController instance = ThemeController();

  static const String _key = 'exim_raw_theme_mode';

  ThemeMode _mode = ThemeMode.system;
  bool _loaded = false;

  ThemeMode get themeMode => _mode;
  bool get loaded => _loaded;

  Future<void> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final index = prefs.getInt(_key);
    if (index != null &&
        index >= 0 &&
        index < ThemeMode.values.length) {
      _mode = ThemeMode.values[index];
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    _mode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_key, mode.index);
    } catch (_) {
      // Save failures are ignored; value stays in memory.
    }
  }

  void toggleTheme() {
    saveThemeMode(
      ThemeMode.values[(_mode.index + 1) % ThemeMode.values.length],
    );
  }
}
