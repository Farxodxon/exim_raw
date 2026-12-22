import 'package:flutter_test/flutter_test.dart';
import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/i18n/strings_generated.dart';

void main() {
  test('har kalit uchun 4 tilga mos bo\'sh bo\'lmagan qiymat bor', () {
    for (final entry in kAppStrings.entries) {
      final byLang = entry.value;
      expect(byLang.length, 4, reason: entry.key);
      for (final lang in AppLang.values) {
        expect(byLang.containsKey(lang), isTrue, reason: '${entry.key}/${lang.jsonKey}');
        expect(byLang[lang], isNotEmpty, reason: '${entry.key}/${lang.jsonKey}');
      }
    }
  });

  test('uz_cyrl qiymati har kalit uchun mavjud', () {
    expect(kAppStrings['nav.order']![AppLang.uzCyrl], '\u0411\u0443\u044e\u0440\u0442\u043c\u0430');
    expect(kAppStrings['nav.materials']![AppLang.uzCyrl], '\u0421\u0438\u0440\u0451\u043b\u0430\u0440');
    expect(kAppStrings['header.theme.light']![AppLang.uzCyrl], '\u0401\u0440\u0443\u0493');
    expect(kAppStrings['header.theme.dark']![AppLang.uzCyrl], '\u049a\u043e\u0440\u043e\u043d\u0493\u0438');
    expect(kAppStrings['action.close']![AppLang.uzCyrl], '\u0401\u043f\u0438\u0448');
    expect(kAppStrings['action.add']![AppLang.uzCyrl], '\u049a\u045e\u0448\u0438\u0448');
    expect(kAppStrings['action.delete']![AppLang.uzCyrl], '\u040e\u0447\u0438\u0440\u0438\u0448');
    expect(kAppStrings['group.info']![AppLang.uzCyrl], '\u041c\u0430\u044a\u043b\u0443\u043c\u043e\u0442\u043d\u043e\u043c\u0430\u043b\u0430\u0440');
  });
}
