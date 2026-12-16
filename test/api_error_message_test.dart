import 'package:exim_raw/core/api_error_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiErrorMessage', () {
    test('PERMIT_EXHAUSTED xabarini tushunarli ko\u0027rsatadi', () {
      final result = ApiErrorMessage.response('{"code":"PERMIT_EXHAUSTED","error":"limit"}', 409);
      expect(result, 'Ruxsatnoma limiti tugagan');
    });

    test('ORDER_DATE_MISSING xabarini tushunarli ko\u0027rsatadi', () {
      final result = ApiErrorMessage.response('{"code":"ORDER_DATE_MISSING","error":"missing"}', 400);
      expect(result, 'Buyurtma sanasi ko\u0027rsatilmagan');
    });

    test('noma\u0027lum code uchun server error matnini qaytaradi', () {
      final result = ApiErrorMessage.response('{"code":"SOME_CODE","error":"Server matni"}', 409);
      expect(result, 'Server matni');
    });

    test('bo\u0027sh va JSON bo\u0027lmagan tana uchun xavfsiz umumiy xabar', () {
      expect(ApiErrorMessage.response('', 400), 'So\u0027rovni bajarib bo\u0027lmadi');
      expect(ApiErrorMessage.response('not-json', 400), 'So\u0027rovni bajarib bo\u0027lmadi');
    });

    test('tafsilotsiz 500 xabarini qaytaradi', () {
      final result = ApiErrorMessage.response('', 500);
      expect(result, 'Server xatosi, keyinroq urinib ko\u0027ring');
    });

    test('warnings maydonini o\u0027qiydi', () {
      final warnings = ApiErrorMessage.warnings('{"warnings":["Birinchi","Ikkinchi"]}');
      expect(warnings, ['Birinchi', 'Ikkinchi']);
    });

    test("PERMIT_MATERIAL_IN_USE xabarini tushunarli ko'rsatadi", () {
      final result = ApiErrorMessage.response(
        '{"code":"PERMIT_MATERIAL_IN_USE","error":"used"}',
        409,
      );
      expect(
        result,
        "Bu xom ashyo qatori kirimlarda ishlatilgan, o'zgartirib yoki o'chirib bo'lmaydi",
      );
    });

    test("PARTNER_IN_USE xabarini tushunarli ko'rsatadi", () {
      final result = ApiErrorMessage.response(
        '{"code":"PARTNER_IN_USE","error":"in_use"}',
        409,
      );
      expect(
        result,
        "Hamkorga bog'langan buyurtmalar bor, o'chirib bo'lmaydi",
      );
    });

    test("COMPANY_EXISTS xabarini tushunarli ko'rsatadi", () {
      final result = ApiErrorMessage.response(
        '{"code":"COMPANY_EXISTS","error":"exists"}',
        409,
      );
      expect(result, "Kompaniya ma'lumoti allaqachon mavjud");
    });

    test("PERMIT_PRODUCT_EXISTS xabarini tushunarli ko'rsatadi", () {
      final result = ApiErrorMessage.response(
        '{"code":"PERMIT_PRODUCT_EXISTS","error":"exists"}',
        409,
      );
      expect(result, "Bu mahsulot ushbu ruxsatnomada allaqachon bor");
    });
  });
}
