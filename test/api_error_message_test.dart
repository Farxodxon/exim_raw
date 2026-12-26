import 'dart:async';
import 'dart:io';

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

    test("yangi xato kodlari uchun o'zbekcha xabarlar", () {
      final expected = {
        'DECLARATION_NUMBER_REQUIRED':
            "Deklaratsiya raqami majburiy. Namuna: 26003/22.06.2026/0051840",
        'DECLARATION_NUMBER_INVALID':
            "Deklaratsiya raqami formati noto'g'ri. Namuna: 26003/22.06.2026/0051840",
        'CUSTOMS_POST_UNKNOWN': "Bojxona posti topilmadi",
        'CUSTOMS_POST_CODE_INVALID':
            "Bojxona posti kodi 5 xonali raqam bo'lishi kerak",
        'CUSTOMS_POST_NAME_REQUIRED': "Bojxona posti nomi majburiy",
        'CUSTOMS_POST_EXISTS':
            "Bunday kodli bojxona posti allaqachon mavjud",
        'CUSTOMS_POST_NOT_FOUND': "Bojxona posti topilmadi",
        'CUSTOMS_POST_IN_USE':
            "Bojxona posti kirimlarda ishlatilgan, o'chirib bo'lmaydi",
        'PERMIT_CHILDREN_LOCKED':
            "Ruxsatnomaga bog'langan ma'lumotlar bor, o'zgartirib bo'lmaydi",
      };
      for (final entry in expected.entries) {
        final result = ApiErrorMessage.response(
          '{"code":"${entry.key}","error":"raw"}',
          400,
        );
        expect(result, entry.value, reason: entry.key);
      }
    });

    test("ruxsatnoma sarlavhasi xato kodlari uchun o'zbekcha xabarlar", () {
      final expected = {
        'PERMIT_NUMBER_REQUIRED': 'Ruxsatnoma raqami majburiy',
        'PERMIT_NUMBER_EXISTS': "Bunday raqamli ruxsatnoma allaqachon mavjud",
        'PERMIT_DATE_INVALID':
            "Sana noto'g'ri yoki amal qilish muddati ruxsatnoma sanasidan oldin",
        'INVALID_ID': "Noto'g'ri ID",
        'VALIDATION_ERROR': "Ma'lumotlar noto'g'ri kiritilgan",
      };
      for (final entry in expected.entries) {
        final result = ApiErrorMessage.response(
          '{"code":"${entry.key}","error":"raw"}',
          400,
        );
        expect(result, entry.value, reason: entry.key);
      }
    });

    test("kirim manbasi xato kodlari uchun o'zbekcha xabarlar", () {
      final expected = {
        'INCOME_SOURCE_INVALID':
            "Kirim manbasi noto'g'ri. Faqat import kirim ruxsat etiladi",
        'DOC_NUMBER_TOO_LONG': "Hujjat raqami 100 belgidan oshmasligi kerak",
      };
      for (final entry in expected.entries) {
        final result = ApiErrorMessage.response(
          '{"code":"${entry.key}","error":"raw"}',
          400,
        );
        expect(result, entry.value, reason: entry.key);
      }
    });

    test("xom ashyo o'chirish va local kirim kodlari uchun xabarlar", () {
      final expected = {
        'RAW_MATERIAL_DELETE_FORBIDDEN':
            "Xom ashyoni o'chirib bo'lmaydi, faqat tahrirlash mumkin",
        'INCOME_LOCAL_REMOVED': "Mahalliy kirimlar olib tashlangan",
      };
      for (final entry in expected.entries) {
        final result = ApiErrorMessage.response(
          '{"code":"${entry.key}","error":"raw"}',
          400,
        );
        expect(result, entry.value, reason: entry.key);
      }
    });

    test("qo'shimcha xato kodlari uchun o'zbekcha xabarlar", () {
      final expected = {
        'INCOME_LOCAL_PERMIT_FORBIDDEN':
            "Mahalliy kirimni ruxsatnomaga bog'lab bo'lmaydi",
        'INCOME_NOT_FOUND': "Kirim topilmadi",
        'MATERIAL_NET_KG_INVALID':
            "Netto (kg) 0 yoki undan katta bo'lishi kerak",
        'PRODUCT_BARCODE_DUPLICATE':
            "Mahsulot shtrixkodi takrorlanmasligi kerak",
        'INVALID_PRODUCT_LINE_ID':
            "Mahsulot qatori ID noto'g'ri yoki ruxsatnomaga tegishli emas",
      };
      for (final entry in expected.entries) {
        final result = ApiErrorMessage.response(
          '{"code":"${entry.key}","error":"raw"}',
          400,
        );
        expect(result, entry.value, reason: entry.key);
      }
    });

    test("mahsulot TN VED xato kodlari uchun o'zbekcha xabarlar", () {
      final expected = {
        'PRODUCT_TNVED_MISSING': "Mahsulotning TN VED kodi kiritilmagan",
        'PRODUCT_TNVED_NOT_IN_PERMIT': "Mahsulot TN VED kodi bu ruxsatnomada yo\u0027q",
        'PERMIT_TNVED_MISMATCH': "Mahsulot TN VED kodiga mos ruxsatnoma topilmadi",
      };
      for (final entry in expected.entries) {
        final result = ApiErrorMessage.response(
          '{"code":"${entry.key}","error":"raw"}',
          400,
        );
        expect(result, entry.value, reason: entry.key);
      }
    });

  test("RAW_MATERIAL_IN_USE xabarini tushunarli ko'rsatadi", () {
    final result = ApiErrorMessage.response(
      '{"code":"RAW_MATERIAL_IN_USE","error":"used"}',
      409,
    );
    expect(result, isNotEmpty);
    expect(
      result,
      "Bu xom ashyo kirim, rasxod, retsept yoki ruxsatnoma qatorlarida ishlatilgan, shuning uchun o'chirib bo'lmaydi.",
    );
  });

  test("INCOME_IN_USE xabarini tushunarli ko'rsatadi", () {
    final result = ApiErrorMessage.response(
      '{"code":"INCOME_IN_USE","error":"used"}',
      409,
    );
    expect(result, isNotEmpty);
    expect(
      result,
      "Bu kirim rasxod taqsimotida ishlatilgan, shuning uchun o'chirib bo'lmaydi.",
    );
  });

  test("SocketException tarmoq xatosi beradi", () {
    final result = ApiErrorMessage.exceptionFromError(SocketException('Failed host lookup'));
    expect(result.message, 'Tarmoq bilan bog\'lanib bo\'lmadi. Internet aloqangizni tekshiring');
  });

  test("TimeoutException vaqt tugagan xabari beradi", () {
    final result = ApiErrorMessage.exceptionFromError(TimeoutException('timeout'));
    expect(result.message, 'So\'rov vaqti tugadi. Keyinroq urinib ko\'ring');
  });

  test("Xom exception matni UI ga chiqmasin", () {
    final result = ApiErrorMessage.exceptionFromError(Exception('Xato: 500'));
    expect(result.message, isNot('Xato: 500'));
    expect(result.message, 'So\'rovni bajarib bo\'lmadi');
  });

  test("ApiException exceptionFromError orqali o'tganda xabar saqlanadi", () {
    final first = ApiErrorMessage.exceptionFromResponse(
      '{"code":"PERMIT_EXHAUSTED","error":"limit"}', 409,
    );
    expect(first.message, 'Ruxsatnoma limiti tugagan');

    final second = ApiErrorMessage.exceptionFromError(first);
    expect(second.message, 'Ruxsatnoma limiti tugagan');
    expect(second.statusCode, 409);
    expect(second.code, 'PERMIT_EXHAUSTED');

    final third = ApiErrorMessage.exceptionFromError(second);
    expect(third.message, 'Ruxsatnoma limiti tugagan');
  });
  });
}
