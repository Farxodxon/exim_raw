import 'package:exim_raw/core/customs_post_form.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validateCustomsPostCode', () {
    test("bo'sh kod rad etiladi", () {
      expect(validateCustomsPostCode(null), isNotNull);
      expect(validateCustomsPostCode(''), isNotNull);
      expect(validateCustomsPostCode('   '), isNotNull);
    });

    test('4 va 6 xonali kod rad etiladi', () {
      expect(validateCustomsPostCode('1234'), isNotNull);
      expect(validateCustomsPostCode('123456'), isNotNull);
    });

    test('harfli kod rad etiladi', () {
      expect(validateCustomsPostCode('12a45'), isNotNull);
      expect(validateCustomsPostCode('abcde'), isNotNull);
    });

    test('26003 kodi qabul qilinadi', () {
      expect(validateCustomsPostCode('26003'), isNull);
      expect(validateCustomsPostCode(' 26003 '), isNull);
    });
  });

  group('validateCustomsPostName', () {
    test("bo'sh nom rad etiladi", () {
      expect(validateCustomsPostName(null), isNotNull);
      expect(validateCustomsPostName(''), isNotNull);
      expect(validateCustomsPostName('   '), isNotNull);
    });

    test('nom trim qilinadi va qabul qilinadi', () {
      expect(validateCustomsPostName(' Toshkent bojxona posti '), isNull);
    });
  });

  group('buildCustomsPostPayload', () {
    test('barcha maydonlar trim qilinadi', () {
      final payload = buildCustomsPostPayload(
        code: ' 26003 ',
        name: '  Toshkent bojxona posti  ',
        department: '  Bojxona boshqarmasi  ',
        transport: "  Temir yo'l  ",
        specialization: '  Eksport  ',
        address: '  Toshkent shahri  ',
        note: '  Izoh  ',
      );

      expect(payload.length, 7);
      expect(payload.keys.toSet(), customsPostPayloadKeys.toSet());
      expect(payload['code'], '26003');
      expect(payload['name'], 'Toshkent bojxona posti');
      expect(payload['department'], 'Bojxona boshqarmasi');
      expect(payload['transport'], "Temir yo'l");
      expect(payload['specialization'], 'Eksport');
      expect(payload['address'], 'Toshkent shahri');
      expect(payload['note'], 'Izoh');
    });

    test("bo'sh ixtiyoriy maydonlar null bo'ladi", () {
      final payload = buildCustomsPostPayload(
        code: '26003',
        name: 'Toshkent bojxona posti',
        department: '   ',
        transport: '',
        specialization: '  ',
        address: '',
        note: '   ',
      );

      expect(payload['department'], isNull);
      expect(payload['transport'], isNull);
      expect(payload['specialization'], isNull);
      expect(payload['address'], isNull);
      expect(payload['note'], isNull);
    });

    test("bo'sh kod yoki nom rad etiladi", () {
      expect(
        () => buildCustomsPostPayload(code: '', name: 'Post'),
        throwsArgumentError,
      );
      expect(
        () => buildCustomsPostPayload(code: '26003', name: '   '),
        throwsArgumentError,
      );
    });
  });
}
