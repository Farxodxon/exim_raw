import 'package:exim_raw/core/declaration_number.dart';
import 'package:exim_raw/utils/material_income.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseDeclarationNumber', () {
    test("to'g'ri raqamni tahlil qiladi", () {
      final result = parseDeclarationNumber('26003/22.06.2026/0051840');

      expect(result, isNotNull);
      expect(result!.normalized, '26003/22.06.2026/0051840');
      expect(result.postCode, '26003');
      expect(result.date, DateTime.utc(2026, 6, 22));
    });

    test("bo'shliqli raqamni tozalab tahlil qiladi", () {
      final result =
          parseDeclarationNumber(' 26003 / 22.06.2026 / 0051840 \t');

      expect(result, isNotNull);
      expect(result!.normalized, '26003/22.06.2026/0051840');
      expect(result.postCode, '26003');
      expect(result.date, DateTime.utc(2026, 6, 22));
    });

    test("bo'sh va null qiymatlar uchun null qaytaradi", () {
      expect(parseDeclarationNumber(null), isNull);
      expect(parseDeclarationNumber(''), isNull);
      expect(parseDeclarationNumber('   \t\n'), isNull);
    });

    test("noto'g'ri format uchun null qaytaradi", () {
      expect(parseDeclarationNumber('26003-22.06.2026-0051840'), isNull);
      expect(parseDeclarationNumber('26003/22.06.2026/005184'), isNull);
      expect(parseDeclarationNumber('26003/22.06.2026/00518400'), isNull);
      expect(parseDeclarationNumber('2600A/22.06.2026/0051840'), isNull);
    });

    test('31.02 sanasini rad etadi', () {
      expect(parseDeclarationNumber('26003/31.02.2026/0051840'), isNull);
    });

    test("29.02.2023 kabisa bo'lmagan sanani rad etadi", () {
      expect(parseDeclarationNumber('26003/29.02.2023/0051840'), isNull);
    });

    test('29.02.2024 kabisa sanasini qabul qiladi', () {
      final result = parseDeclarationNumber('26003/29.02.2024/0051840');

      expect(result, isNotNull);
      expect(result!.normalized, '26003/29.02.2024/0051840');
      expect(result.date, DateTime.utc(2024, 2, 29));
    });

    test('6 xonali post kodini rad etadi', () {
      expect(parseDeclarationNumber('260031/22.06.2026/0051840'), isNull);
    });
  });

  group('maskDeclarationDigits', () {
    test('faqat raqamlarni qolipga joylashtiradi', () {
      expect(
        maskDeclarationDigits('26003220620260051840'),
        '26003/22.06.2026/0051840',
      );
    });

    test("20 ta raqamli raqamni qolipga ajratadi va jonli tekshiruvdan o'tadi", () {
      const raw = '26003220620260051840';
      expect(raw.length, 20);
      final masked = maskDeclarationDigits(raw);
      expect(masked, '26003/22.06.2026/0051840');
      expect(declarationLiveError(masked), isNull);
    });

    test("to'liq yopishtirilgan raqamni o'zgartirmaydi", () {
      expect(
        maskDeclarationDigits('26003/22.06.2026/0051840'),
        '26003/22.06.2026/0051840',
      );
    });

    test('20 dan ortiq raqamni kesadi', () {
      final result = maskDeclarationDigits('5432131122025765432112345');
      expect(result, '54321/31.12.2025/7654321');
      expect(result.replaceAll(RegExp(r'[^0-9]'), '').length, 20);
      final parsed = parseDeclarationNumber(result);
      expect(parsed, isNotNull);
      expect(parsed!.normalized, result);
    });

    test('harflar va boshqa belgilarni tashlaydi', () {
      expect(maskDeclarationDigits('a2b6c0d0e3'), '26003');
      expect(
        maskDeclarationDigits('ab26003-x/22.06.2026/0051840'),
        '26003/22.06.2026/0051840',
      );
    });

    test("bo'sh satr uchun bo'sh qaytaradi", () {
      expect(maskDeclarationDigits(''), '');
      expect(maskDeclarationDigits('abc'), '');
    });
  });

  group('declarationLiveError', () {
    test("bo'sh qiymat uchun majburiy xabarini qaytaradi", () {
      expect(declarationLiveError(''), 'Deklaratsiya raqami majburiy');
      expect(declarationLiveError(null), 'Deklaratsiya raqami majburiy');
      expect(declarationLiveError('   '), 'Deklaratsiya raqami majburiy');
    });

    test("to'liq bo'lmagan raqam uchun xabar qaytaradi", () {
      expect(
        declarationLiveError('26003/22.06.2026/005184'),
        "Raqam to'liq emas. Namuna: 26003/22.06.2026/0051840",
      );
    });

    test('31.02 sanasi uchun xabar qaytaradi', () {
      expect(
        declarationLiveError('26003/31.02.2026/0051840'),
        "Sana noto'g'ri",
      );
    });

    test("to'g'ri raqam uchun null qaytaradi", () {
      expect(declarationLiveError('26003/22.06.2026/0051840'), isNull);
    });
  });

  group('netto va brutto tekshiruvi', () {
    test("netto nol, manfiy va bo'sh bo'lsa xato qaytaradi", () {
      expect(validateNettoKg('0'), isNotNull);
      expect(validateNettoKg('-2'), isNotNull);
      expect(validateNettoKg(''), isNotNull);
      expect(validateNettoKg(null), isNotNull);
    });

    test('netto vergulli qiymatni qabul qiladi', () {
      expect(validateNettoKg('1,5'), isNull);
      expect(parseKgInput('1,5'), 1.5);
    });

    test("brutto nettodan kichik bo'lsa xato qaytaradi", () {
      expect(
        validateBruttoKg('4', '5'),
        "Brutto nettodan kichik bo'lmasin",
      );
      expect(validateBruttoKg('5', '5'), isNull);
      expect(validateBruttoKg('5,5', '1,5'), isNull);
      expect(validateBruttoKg('', '5'), isNull);
      expect(validateBruttoKg(null, '5'), isNull);
    });
  });
}
