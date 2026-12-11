import 'package:exim_raw/utils/material_income.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parsePositiveKg', () {
    test('musbat sonni qabul qiladi', () {
      expect(parsePositiveKg('12.5'), 12.5);
      expect(parsePositiveKg(' 3 '), 3.0);
    });

    test("bo'sh, nol, manfiy va noto'g'ri qiymatlar uchun null qaytaradi", () {
      expect(parsePositiveKg(null), isNull);
      expect(parsePositiveKg(''), isNull);
      expect(parsePositiveKg('0'), isNull);
      expect(parsePositiveKg('-2'), isNull);
      expect(parsePositiveKg('abc'), isNull);
    });
  });
}
