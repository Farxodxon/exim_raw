import 'package:exim_raw/utils/box_volume.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('boxVolumeM3', () {
    test('L/W/H dan hajmni m3 da hisoblaydi', () {
      expect(boxVolumeM3('10', '20', '30'), 0.006);
      expect(boxVolumeM3(100, 50, 40), 0.2);
      expect(boxVolumeM3('11', '20', '30'), 0.007);
    });

    test("nol, bo'sh va noto'g'ri qiymatlar uchun null qaytaradi", () {
      expect(boxVolumeM3('0', '20', '30'), isNull);
      expect(boxVolumeM3('', '20', '30'), isNull);
      expect(boxVolumeM3(null, null, null), isNull);
      expect(boxVolumeM3('10', '20', null), isNull);
      expect(boxVolumeM3('abc', '20', '30'), isNull);
      expect(boxVolumeM3('-1', '20', '30'), isNull);
    });
  });
}
