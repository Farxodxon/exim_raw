// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:exim_raw/core/theme_controller.dart';

void main() {
  test('default theme mode is system and not loaded', () {
    final controller = ThemeController();
    expect(controller.themeMode, ThemeMode.system);
    expect(controller.loaded, isFalse);
  });

  test('toggle cycles system -> light -> dark -> system', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = ThemeController();
    await controller.loadThemeMode();
    expect(controller.themeMode, ThemeMode.system);

    controller.toggleTheme();
    expect(controller.themeMode, ThemeMode.light);

    controller.toggleTheme();
    expect(controller.themeMode, ThemeMode.dark);

    controller.toggleTheme();
    expect(controller.themeMode, ThemeMode.system);
  });

  test('saved theme mode persists after reload', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = ThemeController();
    await controller.loadThemeMode();
    await controller.saveThemeMode(ThemeMode.dark);
    expect(controller.themeMode, ThemeMode.dark);

    final reloaded = ThemeController();
    await reloaded.loadThemeMode();
    expect(reloaded.themeMode, ThemeMode.dark);
  });
}
