import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:exim_raw/i18n/app_lang.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LangController.instance.saveLang(AppLang.uzLatn);
  });

  test('default lang is uzLatn and not loaded', () {
    final controller = LangController();
    expect(controller.lang, AppLang.uzLatn);
    expect(controller.loaded, isFalse);
  });

  test('loadLang defaults to uzLatn when nothing saved', () async {
    final controller = LangController.instance;
    await controller.loadLang();
    expect(controller.lang, AppLang.uzLatn);
    expect(controller.loaded, isTrue);
  });

  test('saveLang persists and restores after reload', () async {
    final controller = LangController.instance;
    await controller.loadLang();
    await controller.saveLang(AppLang.ru);
    expect(controller.lang, AppLang.ru);

    final reloaded = LangController.instance;
    await reloaded.loadLang();
    expect(reloaded.lang, AppLang.ru);
  });

  test('jsonKey maps each enum to its JSON file name', () {
    expect(AppLang.uzLatn.jsonKey, 'uz_latn');
    expect(AppLang.uzCyrl.jsonKey, 'uz_cyrl');
    expect(AppLang.ru.jsonKey, 'ru');
    expect(AppLang.en.jsonKey, 'en');
  });
}
