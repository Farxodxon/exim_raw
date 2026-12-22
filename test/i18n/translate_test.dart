import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/i18n/translate.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LangController.instance.saveLang(AppLang.uzLatn);
  });

  test('tr returns uzLatn value by default', () {
    expect(tr('nav.order'), 'Buyurtma');
    expect(tr('header.lang'), 'Til');
  });

  test('tr follows the selected language', () async {
    await LangController.instance.saveLang(AppLang.ru);
    expect(tr('nav.order'), '\u0417\u0430\u043a\u0430\u0437');
    await LangController.instance.saveLang(AppLang.en);
    expect(tr('nav.order'), 'Order');
    await LangController.instance.saveLang(AppLang.uzLatn);
    expect(tr('nav.order'), 'Buyurtma');
  });

  test('tr unknown key returns the key itself', () {
    expect(tr('no.such.key'), 'no.such.key');
  });

  test('tr explicit lang overrides the controller', () {
    expect(tr('nav.products', lang: AppLang.en), 'Products');
    expect(tr('nav.products', lang: AppLang.ru), '\u041f\u0440\u043e\u0434\u0443\u043a\u0446\u0438\u044f');
  });
}
