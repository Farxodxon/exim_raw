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
