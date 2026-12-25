import 'package:exim_raw/core/document_validators.dart';
import 'package:exim_raw/i18n/app_lang.dart';
import 'package:exim_raw/i18n/translate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('maskDocumentDate', () {
    test("faqat raqam qoldirib, nuqtalarni avtomatik qo'yadi", () {
      expect(maskDocumentDate('30072026'), '30.07.2026');
      expect(maskDocumentDate('30'), '30');
      expect(maskDocumentDate('3007'), '30.07');
      expect(maskDocumentDate('30a07b2026'), '30.07.2026');
      expect(maskDocumentDate('3007202699'), '30.07.2026');
      expect(maskDocumentDate(''), '');
    });
  });

  group('validateDocumentDate', () {
    test("to'g'ri sana", () {
      expect(validateDocumentDate('30.07.2026'), isNull);
      expect(validateDocumentDate('01.01.2020'), isNull);
      expect(validateDocumentDate('31.12.2100'), isNull);
      expect(validateDocumentDate('29.02.2024'), isNull);
      expect(validateDocumentDate(' 30.07.2026 '), isNull);
    });

    test("majburiy sana: bo'sh qiymat", () {
      expect(validateDocumentDate(''), DocumentValidation.required);
      expect(validateDocumentDate('   '), DocumentValidation.required);
      expect(validateDocumentDate(null), DocumentValidation.required);
    });

    test("majburiy sana: faqat probel", () {
      expect(validateDocumentDate(' '), DocumentValidation.required);
      expect(validateDocumentDate('   '), DocumentValidation.required);
      expect(validateDocumentDate('	'), DocumentValidation.required);
    });

    test("31.02.2026 mavjud bo'lmagan sana", () {
      expect(validateDocumentDate('31.02.2026'), DocumentValidation.dateInvalid);
      expect(validateDocumentDate('29.02.2026'), DocumentValidation.dateInvalid);
      expect(validateDocumentDate('32.01.2026'), DocumentValidation.dateInvalid);
    });

    test('11111111 maskaga mos emas', () {
      expect(validateDocumentDate('11111111'), DocumentValidation.dateFormat);
      expect(validateDocumentDate('30.07'), DocumentValidation.dateFormat);
    });

    test("yil 2020-2100 oralig'ida", () {
      expect(validateDocumentDate('31.12.2019'), DocumentValidation.dateYear);
      expect(validateDocumentDate('01.01.2101'), DocumentValidation.dateYear);
    });
  });

  group('validatePalletCount', () {
    test('chegara qiymatlari', () {
      expect(validatePalletCount('0'), DocumentValidation.palletsRange);
      expect(validatePalletCount('1'), isNull);
      expect(validatePalletCount('999'), isNull);
      expect(validatePalletCount('1000'), DocumentValidation.palletsRange);
      expect(validatePalletCount('11111111'), DocumentValidation.palletsRange);
    });

    test("bo'sh qiymat majburiy", () {
      expect(validatePalletCount(''), DocumentValidation.required);
      expect(validatePalletCount('   '), DocumentValidation.required);
      expect(validatePalletCount(null), DocumentValidation.required);
    });
  });

  group('validateDocumentNumber', () {
    test("bo'sh raqam", () {
      expect(validateDocumentNumber(''), DocumentValidation.required);
      expect(validateDocumentNumber('   '), DocumentValidation.required);
      expect(validateDocumentNumber(null), DocumentValidation.required);
    });

    test('trim va 30 belgi chegarasi', () {
      expect(validateDocumentNumber('  INV-1  '), isNull);
      expect(validateDocumentNumber('A' * 30), isNull);
      expect(validateDocumentNumber('A' * 31), DocumentValidation.maxLength);
    });
  });

  group('validateVehicleNumber', () {
    test('ruxsat etilgan belgilar', () {
      expect(validateVehicleNumber('01 A 123 BC'), isNull);
      expect(validateVehicleNumber('01-A/123'), isNull);
      expect(
          validateVehicleNumber('\u0410\u0411 123 \u0421\u0414'), isNull);
      expect(validateVehicleNumber(' 01 A 123  '), isNull);
    });

    test("noto'g'ri belgi va uzunlik", () {
      expect(validateVehicleNumber('AB@12'), DocumentValidation.vehicleChars);
      expect(validateVehicleNumber('AB_12'), DocumentValidation.vehicleChars);
      expect(validateVehicleNumber('A' * 31), DocumentValidation.maxLength);
      expect(validateVehicleNumber(''), DocumentValidation.required);
    });
  });

  group('xabarlar 4 tilda', () {
    const keys = [
      DocumentValidation.required,
      DocumentValidation.dateFormat,
      DocumentValidation.dateInvalid,
      DocumentValidation.dateYear,
      DocumentValidation.palletsRange,
      DocumentValidation.maxLength,
      DocumentValidation.vehicleChars,
    ];

    test('har bir kalit barcha tillarda mavjud', () {
      for (final key in keys) {
        for (final lang in AppLang.values) {
          final message = tr(key, lang: lang);
          expect(message, isNotEmpty, reason: '$key/${lang.jsonKey}');
          expect(message, isNot(key), reason: '$key/${lang.jsonKey}');
        }
      }
    });

    test('xabarlar tanlangan tilda kutilgan matnni beradi', () {
      expect(tr(DocumentValidation.dateInvalid, lang: AppLang.ru),
          '\u041d\u0435\u0441\u0443\u0449\u0435\u0441\u0442\u0432\u0443\u044e\u0449\u0430\u044f \u0434\u0430\u0442\u0430');
      expect(tr(DocumentValidation.palletsRange, lang: AppLang.en),
          'Whole number from 1 to 999');
      expect(tr(DocumentValidation.required, lang: AppLang.uzLatn), 'Majburiy');
    });
  });
}
