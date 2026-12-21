import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;

  const ApiException(this.message, {this.statusCode, this.code});

  @override
  String toString() => message;
}

class ApiErrorMessage {
  static const Map<String, String> _messages = {
    'PERMIT_LIMIT_EXCEEDED': 'Ruxsatnoma limiti oshib ketdi',
    'PERMIT_EXPIRED': 'Ruxsatnoma muddati tugagan yoki amal qilish sanasi mos kelmadi',
    'PERMIT_ATTACHED_FIELD_LOCKED': 'Ruxsatnomaga biriktirilgan maydonni o\u0027zgartirish mumkin emas',
    'INVALID_PERMIT_ID': 'Ruxsatnoma raqami yoki ID noto\u0027g\u0027ri',
    'PERMIT_EXHAUSTED': 'Ruxsatnoma limiti tugagan',
    'ORDER_DATE_MISSING': 'Buyurtma sanasi ko\u0027rsatilmagan',
    'INTERNAL_ERROR': 'Ichki server xatosi. Keyinroq urinib ko\u0027ring',
    'PERMIT_NOT_FOUND': "Ruxsatnoma topilmadi",
    'PERMIT_IN_USE': "Ruxsatnomaga bog'langan kirimlar bor, o'chirib bo'lmaydi",
    'LINE_NAME_REQUIRED': "Qator nomi kiritilmagan",
    'QTY_PCS_INVALID': "Dona soni noto'g'ri",
    'NET_KG_INVALID': "Netto (kg) noto'g'ri",
    'VALUE_USD_INVALID': "Qiymat (USD) noto'g'ri",
    'PERMIT_LINE_EXISTS': "Bunday qator ushbu ruxsatnomada allaqachon bor",
    'PERMIT_LINE_NOT_FOUND': "Ruxsatnoma qatori topilmadi",
    'MATERIAL_NAME_REQUIRED': "Xom ashyo nomi kiritilmagan",
    'MATERIAL_SECTION_INVALID': "Bo'lim noto'g'ri (import yoki local)",
    'INVALID_RAW_MATERIAL_ID': "Xom ashyo tanlovi noto'g'ri",
    'RAW_MATERIAL_NOT_FOUND': "Tanlangan xom ashyo topilmadi",
    'RAW_MATERIAL_IN_USE': "Bu xom ashyo kirim, rasxod, retsept yoki ruxsatnoma qatorlarida ishlatilgan, shuning uchun o'chirib bo'lmaydi.",
    'MATERIAL_LINE_INVALID': "Qator raqami noto'g'ri",
    'MATERIAL_LINE_EXISTS': "Bu qator raqami ushbu ruxsatnomada allaqachon bor",
    'PERMIT_MATERIAL_IN_USE': "Bu xom ashyo qatori kirimlarda ishlatilgan, o'zgartirib yoki o'chirib bo'lmaydi",
    'PERMIT_MATERIAL_NOT_FOUND': "Ruxsatnoma xom ashyo qatori topilmadi",
    'PRODUCT_BARCODE_REQUIRED': "Mahsulot shtrixkodi kiritilmagan",
    'PRODUCT_NOT_FOUND': "Bunday shtrixkodli mahsulot topilmadi",
    'PERMIT_PRODUCT_EXISTS': "Bu mahsulot ushbu ruxsatnomada allaqachon bor",
    'PERMIT_PRODUCT_NOT_FOUND': "Ruxsatnoma mahsuloti topilmadi",
    'COMPANY_NAME_REQUIRED': "Kompaniya nomi kiritilmagan",
    'COMPANY_EXISTS': "Kompaniya ma'lumoti allaqachon mavjud",
    'COMPANY_NOT_FOUND': "Kompaniya ma'lumoti topilmadi",
    'PARTNER_IN_USE': "Hamkorga bog'langan buyurtmalar bor, o'chirib bo'lmaydi",
    'PARTNER_NOT_FOUND': "Hamkor topilmadi",
    'DECLARATION_NUMBER_REQUIRED': "Deklaratsiya raqami majburiy. Namuna: 26003/22.06.2026/0051840",
    'DECLARATION_NUMBER_INVALID': "Deklaratsiya raqami formati noto'g'ri. Namuna: 26003/22.06.2026/0051840",
    'INCOME_SOURCE_INVALID': "Kirim manbasi noto'g'ri. Faqat import kirim ruxsat etiladi",
    'RAW_MATERIAL_DELETE_FORBIDDEN': "Xom ashyoni o'chirib bo'lmaydi, faqat tahrirlash mumkin",
    'INCOME_LOCAL_REMOVED': "Mahalliy kirimlar olib tashlangan",
    'DOC_NUMBER_TOO_LONG': "Hujjat raqami 100 belgidan oshmasligi kerak",
    'CUSTOMS_POST_UNKNOWN': "Bojxona posti topilmadi",
    'CUSTOMS_POST_CODE_INVALID': "Bojxona posti kodi 5 xonali raqam bo'lishi kerak",
    'CUSTOMS_POST_NAME_REQUIRED': "Bojxona posti nomi majburiy",
    'CUSTOMS_POST_EXISTS': "Bunday kodli bojxona posti allaqachon mavjud",
    'CUSTOMS_POST_NOT_FOUND': "Bojxona posti topilmadi",
    'CUSTOMS_POST_IN_USE': "Bojxona posti kirimlarda ishlatilgan, o'chirib bo'lmaydi",
    'PERMIT_CHILDREN_LOCKED': "Ruxsatnomaga bog'langan ma'lumotlar bor, o'zgartirib bo'lmaydi",
    'PERMIT_NUMBER_REQUIRED': "Ruxsatnoma raqami majburiy",
    'PERMIT_NUMBER_EXISTS': "Bunday raqamli ruxsatnoma allaqachon mavjud",
    'PERMIT_DATE_INVALID': "Sana noto'g'ri yoki amal qilish muddati ruxsatnoma sanasidan oldin",
    'INVALID_ID': "Noto'g'ri ID",
    'VALIDATION_ERROR': "Ma'lumotlar noto'g'ri kiritilgan",
    'INCOME_LOCAL_PERMIT_FORBIDDEN': "Mahalliy kirimni ruxsatnomaga bog'lab bo'lmaydi",
    'INCOME_IN_USE': "Bu kirim rasxod taqsimotida ishlatilgan, shuning uchun o'chirib bo'lmaydi.",
    'INCOME_NOT_FOUND': "Kirim topilmadi",
    'MATERIAL_NET_KG_INVALID': "Netto (kg) 0 yoki undan katta bo'lishi kerak",
    'PRODUCT_BARCODE_DUPLICATE': "Mahsulot shtrixkodi takrorlanmasligi kerak",
    'PRODUCT_TNVED_MISSING': "Mahsulotning TN VED kodi kiritilmagan",
    'PRODUCT_TNVED_NOT_IN_PERMIT': "Mahsulot TN VED kodi bu ruxsatnomada yo\u0027q",
    'PERMIT_TNVED_MISMATCH': "Mahsulot TN VED kodiga mos ruxsatnoma topilmadi",
    'INVALID_PRODUCT_LINE_ID': "Mahsulot qatori ID noto'g'ri yoki ruxsatnomaga tegishli emas",
    'CATEGORY_NOT_FOUND': "Kategoriya topilmadi",
    'BARCODES_EMPTY': "Kamida bitta mahsulot tanlang",
    'BARCODES_NOT_IN_CATEGORY': "Tanlangan mahsulotlar bu kategoriyaga tegishli emas",
    'GRAMS_PER_UNIT_INVALID': "1 dona uchun gram musbat son bo'lishi kerak",
  };

  static String response(String body, int statusCode) {
    String? code;
    String? error;

    if (body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) {
          code = decoded['code']?.toString().trim();
          error = decoded['error']?.toString().trim();
        } else if (decoded is Map) {
          code = decoded['code']?.toString().trim();
          error = decoded['error']?.toString().trim();
        }
      } catch (_) {}
    }

    if (code != null && code.isNotEmpty) {
      final known = _messages[code];
      if (known != null) {
        return known;
      }
      if (error != null && error.isNotEmpty) {
        return error;
      }
    }

    if (error != null && error.isNotEmpty) {
      return error;
    }

    if (statusCode == 500) {
      return 'Server xatosi, keyinroq urinib ko\u0027ring';
    }

    return 'So\u0027rovni bajarib bo\u0027lmadi';
  }

  static ApiException exceptionFromResponse(String body, int statusCode) {
    String? code;
    if (body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map) {
          code = decoded['code']?.toString().trim();
        }
      } catch (_) {}
    }
    return ApiException(
      response(body, statusCode),
      statusCode: statusCode,
      code: code,
    );
  }

  static ApiException exceptionFromError(Object error) {
    if (error is TimeoutException) {
      return const ApiException('So\u0027rov vaqti tugadi. Keyinroq urinib ko\u0027ring');
    }
    if (error is SocketException) {
      return const ApiException('Tarmoq bilan bog\u0027lanib bo\u0027lmadi. Internet aloqangizni tekshiring');
    }
    if (error is http.ClientException) {
      return const ApiException('Server bilan bog\u0027lanishda xato yuz berdi');
    }
    if (error is ApiException) {
      return error;
    }
    return const ApiException('So\u0027rovni bajarib bo\u0027lmadi');
  }

  static List<String> warnings(dynamic body) {
    dynamic decoded = body;
    if (body is String) {
      if (body.trim().isEmpty) return const [];
      try {
        decoded = jsonDecode(body);
      } catch (_) {
        return const [];
      }
    }

    if (decoded is! Map) return const [];

    final warnings = decoded['warnings'];
    if (warnings is List) {
      return warnings
          .map((item) {
            if (item is Map) {
              return item['message']?.toString() ?? item['text']?.toString() ?? '';
            }
            return item?.toString() ?? '';
          })
          .where((text) => text.trim().isNotEmpty)
          .toList();
    }
    if (warnings is String && warnings.trim().isNotEmpty) {
      return [warnings.trim()];
    }
    return const [];
  }
}
