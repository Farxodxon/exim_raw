import 'package:exim_raw/core/declaration_number.dart';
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
}
