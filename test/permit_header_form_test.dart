import 'package:exim_raw/core/permit_header_form.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validatePermitNumber', () {
    test("bo'sh raqam rad etiladi", () {
      expect(validatePermitNumber(null), isNotNull);
      expect(validatePermitNumber(''), isNotNull);
      expect(validatePermitNumber('   '), isNotNull);
    });

    test("to'g'ri raqam qabul qilinadi", () {
      expect(validatePermitNumber('26003/22.06.2026/0051840'), isNull);
      expect(validatePermitNumber(' 26003/22.06.2026/0051840 '), isNull);
    });
  });

  group('validatePermitDate', () {
    test("bo'sh sana rad etiladi", () {
      expect(validatePermitDate(null), isNotNull);
      expect(validatePermitDate(''), isNotNull);
      expect(validatePermitDate('   '), isNotNull);
    });

    test("31.02 va noto'g'ri format rad etiladi", () {
      expect(validatePermitDate('2026-02-31'), isNotNull);
      expect(validatePermitDate('31.02.2026'), isNotNull);
      expect(validatePermitDate('2026-13-01'), isNotNull);
    });

    test("to'g'ri sana qabul qilinadi", () {
      expect(validatePermitDate('2026-06-22'), isNull);
      expect(validatePermitDate(' 2026-06-22 '), isNull);
      expect(validatePermitDate('2024-02-29'), isNull);
    });
  });

  group('validateValidUntil', () {
    test("bo'sh valid_until ruxsat etiladi", () {
      expect(validateValidUntil(null, '2026-06-22'), isNull);
      expect(validateValidUntil('', '2026-06-22'), isNull);
      expect(validateValidUntil('   ', '2026-06-22'), isNull);
    });

    test('permit_date dan oldingi sana rad etiladi', () {
      expect(validateValidUntil('2026-06-21', '2026-06-22'), isNotNull);
    });

    test('permit_date ga teng va keyingi sana ruxsat etiladi', () {
      expect(validateValidUntil('2026-06-22', '2026-06-22'), isNull);
      expect(validateValidUntil('2026-06-23', '2026-06-22'), isNull);
    });

    test("haqiqiy bo'lmagan sana rad etiladi", () {
      expect(validateValidUntil('2026-02-31', '2026-06-22'), isNotNull);
      expect(validateValidUntil('not-a-date', '2026-06-22'), isNotNull);
    });
  });

  group('parseContractIds', () {
    test("vergul bilan ajratilgan ro'yxatni tozalaydi", () {
      expect(parseContractIds('a, b,, c '), ['a', 'b', 'c']);
    });

    test("bo'sh yozuvlar tashlanadi", () {
      expect(parseContractIds(''), isEmpty);
      expect(parseContractIds(' , ,  '), isEmpty);
    });
  });
}
